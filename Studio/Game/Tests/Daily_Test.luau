-- the Fake of the Day: one guess, the same thing for everybody, numbers that nobody makes up and nobody counts twice, and the card with seven marks
-- Stand-ins: Shops
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Net, Fake = require(Game.Config), require(Game.Net), require(script.Parent.Fake)
	local Bus, Live, Store, Forge, Profiles, Stock, Models = require(Server.Bus), require(Server.Live), require(Server.Store), require(Server.Forge), require(Server.Profiles), require(Server.Stock), require(Server.Models)
	local Shops, Offers = require(Server.Shops), require(Server.Offers)
	Store.memory()
	Models.off = true
	function Offers.policy() return {} end -- nobody asks Roblox here
	local given, dropped, n = {}, {}, 0
	Models.give = function(_, item) n += 1; given["k" .. n] = item return "k" .. n end
	Models.drop = function(_, key) table.insert(dropped, key) end
	local DAY = 20812
	local time0 = (DAY + 1) * 86400 - 20 -- shortly before midnight: who has not been saved for longer than Config.SAVE.lock does not count
	Profiles.time = function() return time0 end
	local Daily = require(Server.Daily)
	Daily.rng = Random.new(5)
	local called, cards = {}, {}
	Bus.on("called", function(p, right, item, what) table.insert(called, { p, right, item.id, what }) end)
	Bus.on("card", function(p, right, marks, full) table.insert(cards, { p, right, marks, full }) end)
	Live.start(); Stock.start(); Shops.start(); Offers.start(); Daily.start(); Profiles.start()
	local now = 1000
	local function run(seconds) for _ = 1, seconds * 5 do now += 0.2; Daily.step(now) end end
	local function new(name) local p = Fake.player(name); Profiles.enter(p) return p end
	local function hello(p) return Bus.helloFor(p).daily end
	local function heard(p) return Fake.sent(Net, p, "daily") end
	local function today() return Forge.daily(math.floor(time0 / 86400)).fake ~= nil end -- is it a fake?
	local function guess(p, right) -- he looks at it and says what he thinks
		Net.call("daily", p)
		local ok, answer = Net.call("vote", p, { fake = today() == right })
		t.ok(ok, answer)
		return answer
	end
	local function crowd(name, count, isRight) -- people who come, guess and go: only eight have room here
		for i = 1, count do local p = new(name .. i); guess(p, isRight(i)); Profiles.leave(p) end
	end
	local thing = Forge.daily(DAY)
	local truth = thing.fake ~= nil
	local ann = new("Ann")

	t.test("nobody knows it before the guess", function()
		local h = hello(ann)
		t.equal(h, { day = DAY, id = thing.id, done = false, fooled = false, card = { marks = {}, full = 0 } })
		t.equal(Fake.secret(h), nil)
	end)
	t.test("no guess without looking, no wrong words, no saved game", function()
		local ok, why = Net.call("vote", ann, { fake = true }); t.no(ok); t.ok(string.find(why, "Look at it first"))
		t.no((Net.call("vote", ann, { fake = "yes" }))); t.no((Net.call("vote", ann, {})))
		t.equal({ Net.call("vote", Fake.player("Bob"), { fake = true }) }, { false, "loading" })
		t.equal({ Net.call("daily", Fake.player("Bob")) }, { false, "loading" })
		t.equal(Profiles.get(ann).daily, nil); t.equal(#cards, 0)
	end)
	t.test("a right guess, only once", function()
		local ok, a = Net.call("daily", ann); t.ok(ok); t.ok(given[a.key])
		t.equal(given[a.key].id, thing.id)
		local _, b = Net.call("daily", ann); t.equal(b.key, a.key, "one copy")
		local before = Stock.coins(ann)
		local good, answer = Net.call("vote", ann, { fake = truth })
		t.ok(good); t.equal(Stock.coins(ann) - before, Config.DAILY.right)
		t.equal(answer.right, true); t.equal(answer.truth, truth and "fake" or "real"); t.equal(answer.coins, Config.DAILY.right); t.equal(answer.eye, Config.EYE.daily)
		t.equal(answer.flaws, Forge.flaws(thing)); t.equal({ answer.fooled, answer.card }, { false, { marks = { true }, full = 0 } })
		t.equal(called, { { ann, true, thing.id, "daily" } }); t.equal(cards, { { ann, true, 1, 0 } })
		t.ok(table.find(dropped, a.key), "copy is gone")
		local news = heard(ann); t.equal(news[#news].done, true); t.equal(news[#news].truth, answer.truth); t.equal(news[#news].card, answer.card)
		for _, word in { true, false } do t.no((Net.call("vote", ann, { fake = word }))) end
		Net.call("daily", ann); t.no((Net.call("vote", ann, { fake = truth })), "also not after looking again")
		t.equal(Stock.coins(ann) - before, Config.DAILY.right); t.equal({ #called, #cards, #Profiles.get(ann).card.marks }, { 1, 1, 1 })
	end)
	t.test("a wrong guess brings a little, and a mark too", function()
		local bob = new("Bob"); local before = Stock.coins(bob)
		local answer = guess(bob, false)
		t.equal(answer.right, false); t.equal(answer.eye, 0); t.equal(Stock.coins(bob) - before, Config.DAILY.wrong); t.equal(answer.card, { marks = { false }, full = 0 })
		Profiles.leave(bob)
	end)

	---------------------------------------------------------------- how many were fooled
	local store = Store.open("Daily_v1")
	local function saved(day) local _, v = store:read(tostring(day)); return v and { v.right, v.wrong } end
	t.test("nobody says a number before the store has answered", function()
		t.equal(hello(ann).fooled, false, "two have guessed here. But how many in the world?")
		Store.trouble = function() return "no answer" end
		table.clear(Net.log); run(Config.SAVE.daily * 2 + 1)
		t.equal(hello(ann).fooled, false, "that was no answer"); t.equal(heard(ann), {})
		Store.trouble = nil; run(Config.SAVE.daily + 6)
		t.equal(hello(ann).fooled, { n = 2, wrong = 1 }); t.equal(heard(ann), { { fooled = { n = 2, wrong = 1 } } })
	end)
	t.test("every guess counts at once", function()
		crowd("P", 38, function(i) return i % 4 == 0 end) -- 9 of 38 are right
		t.equal(hello(ann).fooled, { n = 40, wrong = 30 })
	end)
	t.test("written once, also when the answer gets lost", function()
		t.equal(saved(DAY), { 1, 1 })
		local times = 0
		Store.trouble = function(what) if what == "update" then times += 1; return "no answer", times == 1 end end -- the first one is written all the same, the others are not
		run(Config.SAVE.daily + 1)
		t.ok(times >= 5, "it was tried")
		t.equal(hello(ann).fooled, { n = 40, wrong = 30 }, "nothing is counted twice while it hangs")
		Store.trouble = nil
		run(Config.SAVE.daily + 1)
		t.equal(saved(DAY), { 10, 30 })
		run(Config.SAVE.daily * 3)
		t.equal(saved(DAY), { 10, 30 }, "later too")
		t.equal(hello(ann).fooled, { n = 40, wrong = 30 })
	end)
	t.test("other servers count too, and everybody hears it once", function()
		store:update(tostring(DAY), function(old) return { right = old.right + 60, wrong = old.wrong, seen = old.seen } end)
		table.clear(Net.log)
		run(Config.SAVE.daily * 2 + 10)
		t.equal(hello(ann).fooled, { n = 100, wrong = 30 }); t.equal(heard(ann), { { fooled = { n = 100, wrong = 30 } } })
	end)
	t.test("everybody hears new numbers, but at most every five seconds", function()
		table.clear(Net.log)
		for i = 1, 20 do crowd("Q" .. i, 1, function() return i % 2 == 0 end); run(0.6) end -- 20 guesses in 12 seconds, at last only the number of all changes
		local list = heard(ann); t.ok(#list >= 2 and #list <= 3, #list .. " messages")
		run(5); list = heard(ann); t.equal(list[#list], { fooled = { n = 120, wrong = 40 } })
		crowd("R", 1, function() return true end); run(5); list = heard(ann); t.equal(list[#list], { fooled = { n = 121, wrong = 40 } }, "only n is new")
		local before = #list; run(120); t.equal(#heard(ann), before, "the same numbers are no news")
	end)
	t.test("whose game could not be loaded does not count, but he gets his mark", function()
		run(Config.SAVE.daily); local before = saved(DAY)
		local eve = Fake.player("Eve")
		Store.trouble = function() return "no answer" end; Profiles.enter(eve); Store.trouble = nil
		t.no(Profiles.safe(eve)); t.equal(guess(eve, false).card, { marks = { false }, full = 0 })
		run(Config.SAVE.daily + 1); t.equal(saved(DAY), before)
		Profiles.leave(eve); Profiles.enter(eve); t.equal({ hello(eve).done, hello(eve).card }, { false, { marks = {}, full = 0 } }, "nothing of it was saved"); Profiles.leave(eve)
	end)
	t.test("midnight", function()
		local before = saved(DAY)
		local late, looks = new("Late"), new("Looks")
		guess(late, true) -- this guess still waits for the store
		local _, a = Net.call("daily", looks)
		table.clear(Net.log); table.clear(dropped)
		time0 += 25
		run(0.2)
		local next_ = Forge.daily(DAY + 1)
		local h = hello(ann)
		t.equal({ h.day, h.id, h.done, h.truth, h.fooled }, { DAY + 1, next_.id, false, nil, false }, "and nobody knows a number of the new day yet")
		t.ok(table.find(dropped, a.key), "yesterday's copy is gone")
		local news = heard(late)[1]
		t.equal({ news.day, news.done, news.truth, news.flaws, news.right, news.tier, news.fooled, news.card }, { DAY + 1, false, false, false, false, false, false, { marks = { true }, full = 0 } })
		t.no((Net.call("vote", looks, { fake = true })), "he has not seen the new one")
		t.equal(Profiles.get(looks).daily, nil)
		Net.call("daily", late)
		local ok, answer = Net.call("vote", late, { fake = true })
		t.ok(ok, "a new day, a new guess"); t.equal(answer.truth, next_.fake and "fake" or "real")
		run(Config.SAVE.daily * 2 + 21)
		t.equal(saved(DAY), { before[1] + 1, before[2] }, "the late guess belongs to the old day")
		local new_ = saved(DAY + 1); t.equal(new_[1] + new_[2], 1); t.equal(hello(ann).fooled, { n = 1, wrong = new_[2] })
		Profiles.leave(late); Profiles.leave(looks)
	end)
	t.test("a clock that goes back changes nothing", function()
		time0 -= 5
		run(1)
		t.equal(hello(ann).day, DAY + 1)
		local p = new("Back"); Profiles.get(p).daily = { day = DAY + 2, fake = true, right = true } -- he comes from a server whose clock is ahead
		Net.call("daily", p); t.no((Net.call("vote", p, { fake = true })))
		t.equal(Profiles.get(p).daily.day, DAY + 2); Profiles.leave(p)
		time0 += 5
	end)
	t.test("an answer that comes after midnight says nothing about the new day", function()
		for _, on in { "read", "update" } do -- once we only ask, once a guess is on its way
			run(Config.SAVE.daily + 1)
			local day = hello(ann).day
			if on == "update" then crowd("Owl", 1, function() return true end) end
			local wait_, asked = true, {}
			Store.trouble = function(what, key) if wait_ then asked[what .. " " .. key] = true end; while wait_ do task.wait() end end
			run(Config.SAVE.daily + 1); t.ok(asked[on .. " " .. day], "it has asked")
			time0 += 86400; run(Config.SAVE.daily + 21); t.equal({ hello(ann).day, hello(ann).fooled }, { day + 1, false })
			wait_ = false; for _ = 1, 3 do task.wait() end
			Store.trouble = nil; t.equal(saved(day)[1] + saved(day)[2], on == "update" and 2 or 1, "yesterday there were so many")
			t.equal(hello(ann).fooled, on == "update" and { n = 0, wrong = 0 }, "that was the number of yesterday") -- after the guess of yesterday it has asked for today at once
			run(Config.SAVE.daily + 1); t.equal(hello(ann).fooled, { n = 0, wrong = 0 }, "nobody in the world has guessed yet")
			crowd("Early", 1, function() return true end)
		end
	end)
	t.test("leaving takes the copy away", function()
		local p = new("Gone"); local _, a = Net.call("daily", p)
		Profiles.leave(p); t.ok(table.find(dropped, a.key))
	end)
	t.test("a store that never answers does not stop the game", function()
		run(Config.SAVE.daily + 1); local day = hello(ann).day; local before = saved(day)
		Store.trouble = function() return "down" end
		local p = new("Down"); Store.trouble = nil; Profiles.enter(p); p = new("Up"); Store.trouble = function() return "down" end
		guess(p, true); run(Config.SAVE.daily * 4); t.equal(Bus.errors, 0)
		t.equal(hello(ann).fooled, { n = before[1] + before[2] + 1, wrong = before[2] }, "what we knew already stays, and our own guess is in it")
		Store.trouble = nil
		run(Config.SAVE.daily + 1); t.equal(saved(day), { before[1] + 1, before[2] }); Profiles.leave(p)
	end)

	---------------------------------------------------------------- the card
	local function tomorrow(days) time0 += 86400 * (days or 1); run(0.2) end
	t.test("the card: seven guesses, right or wrong, make it full", function()
		tomorrow()
		local p = new("Card"); local data, live = Profiles.get(p), Live.shop(Shops.plot(p))
		local marks, throws = {}, data.extra.throws
		t.equal(live:GetAttribute("Cards"), 0)
		for i = 1, 7 do
			if i > 1 then tomorrow(i == 4 and 9 or 1) end -- once he does not play for some days. That costs nothing
			t.equal(hello(p).card, { marks = marks, full = 0 }); t.no(hello(p).done)
			local right, full = i % 3 ~= 1, i == 7 and 1 or 0
			table.insert(marks, right)
			t.equal(guess(p, right).card, { marks = marks, full = full }); t.equal(hello(p).card, { marks = marks, full = full }); t.equal(cards[#cards], { p, right, i, full })
			t.equal({ data.extra.throws - throws, live:GetAttribute("Cards") }, { full * Config.DAILY.throws, full }, "guess " .. i)
		end
		table.clear(Net.log); tomorrow()
		t.equal({ hello(p).card, heard(p)[1].card }, { { marks = {}, full = 1 }, { marks = {}, full = 1 } }, "a new day, a new card")
		t.equal(guess(p, false).card, { marks = { false }, full = 1 }); t.equal(cards[#cards], { p, false, 1, 1 }); t.equal({ data.extra.throws - throws, live:GetAttribute("Cards") }, { 3, 1 })
		-- he goes home and comes back
		Profiles.leave(p); t.equal(live:GetAttribute("Cards"), 0, "his sign goes with him"); local other = new("Other"); t.equal(live:GetAttribute("Cards"), 0); Profiles.leave(other)
		Profiles.enter(p); t.equal(live:GetAttribute("Cards"), 1); t.equal(hello(p).card, { marks = { false }, full = 1 })
		for _ = 2, 7 do tomorrow(); guess(p, true) end
		t.equal({ Profiles.get(p).card.full, live:GetAttribute("Cards"), Profiles.get(p).extra.throws - throws }, { 2, 2, 6 }, "the second one"); Profiles.leave(p)
	end)
	t.test("nine people have only eight shops: nobody breaks anything without one", function()
		local list = {}
		for i = 1, 9 do list[i] = new("Many" .. i) end
		t.equal(Shops.plot(list[9]), nil); Profiles.get(list[9]).card = { marks = { true, true, true, true, true, true }, full = 0 }
		t.equal(guess(list[9], true).card.full, 1)
		for _, p in list do Profiles.leave(p) end
		t.equal(Bus.errors, 0)
	end)
	t.test("the door for testing: a card with so many marks, and one more guess", function()
		local p = new("Tester"); guess(p, true); table.clear(Net.log)
		Daily.card(p, 6)
		local news = heard(p)[1]; t.equal({ news.done, news.right, news.truth, news.flaws, #news.card.marks }, { false, false, false, false, 6 })
		t.equal(guess(p, false).card.full, 1)
		for n, is in { [-3] = 0, [0] = 0, [3] = 3, [99] = 0 } do Daily.card(p, n); t.equal(#hello(p).card.marks, is, n .. " marks") end -- a full one from before looks like a new one
		Daily.card(Fake.player("No"), 3); Profiles.leave(p)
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
	t.test("a server that closes writes the guesses of its last minute", function()
		run(Config.SAVE.daily + 1)
		local d = math.floor(time0 / 86400)
		local was, eve = saved(d) or { 0, 0 }, new("Eve")
		guess(eve, false); Profiles.leave(eve); t.equal(saved(d) or { 0, 0 }, was, "normally they are written once a minute")
		Bus.fire("closing"); task.wait(); t.equal(saved(d), { was[1], was[2] + 1 })
	end)
	t.test("nothing secret, no trouble", function()
		for _, q in Net.log do t.equal(Fake.secret(q[3]), nil, q[2]) end
		t.equal(Bus.errors, 0)
	end)
end
