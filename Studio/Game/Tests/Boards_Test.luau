-- the leaderboards and the newspaper
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Fake = require(Game.Config), require(script.Parent.Fake)
	local Bus, Live, Store, Profiles, Stock = require(Server.Bus), require(Server.Live), require(Server.Store), require(Server.Profiles), require(Server.Stock)
	Store.memory()
	local Boards = require(Server.Boards)
	Boards.rng = Random.new(3)
	local asked = {}
	Boards.names = function(ids)
		local out = {}
		for _, id in ids do table.insert(asked, id); if id ~= "13" then out[id] = "N" .. id end end
		return out
	end
	Live.start(); Stock.start(); Boards.start(); Profiles.start()
	local now = 1000
	local function run(seconds) for _ = 1, seconds * 5 do now += 0.2; Boards.step(now) end end
	local live = game:GetService("ReplicatedStorage").Live.Boards
	local function rows(name)
		local out = {}
		for i = 1, 8 do local who = live[name]:GetAttribute("Name" .. i); if who then table.insert(out, { who, live[name]:GetAttribute("Value" .. i) }) end end
		return out
	end
	local function new(name, id, fields)
		local p = Fake.player(name, id); Profiles.enter(p)
		local d = Profiles.get(p)
		for k, v in fields or {} do if k == "fooled" then d.stats.fooled = v else d[k] = v end end
		return p
	end
	local requests = {}
	Store.trouble = function(what) requests[what] = (requests[what] or 0) + 1 end

	t.test("nobody is here", function()
		run(30)
		for _, b in { "Richest", "Bluff", "Collectors", "Eyes" } do t.equal(rows(b), {}) end
		t.equal(live:GetAttribute("Headline"), "WHO SPOTS THE FIRST FAKE?")
	end)
	local ann, ben, cat
	t.test("three people, ties, and nobody with nothing", function()
		ann, ben, cat = new("Ann", 21, { coins = 500, eye = 70, fooled = 3, found = { boltbot = true, winklo = true } }), new("Ben", 22, { coins = 900, eye = 70 }), new("Cat", 23, { coins = 100 })
		run(6)
		t.equal(rows("Richest"), { { "Ben", 900 }, { "Ann", 500 }, { "Cat", 100 } })
		t.equal(rows("Eyes"), { { "Ann", 70 }, { "Ben", 70 } }); t.equal(rows("Bluff"), { { "Ann", 3 } }); t.equal(rows("Collectors"), { { "Ann", 2 } })
		Stock.earn(ann, 1000, "gift"); run(6)
		t.equal(rows("Richest")[1], { "Ann", 1500 })
	end)
	t.test("held coins still belong to him", function()
		Stock.hold(ann, "auction", 1400); run(6); t.equal(rows("Richest")[1], { "Ann", 1500 }); Stock.hold(ann, "auction", nil)
	end)
	t.test("200 people in the store", function()
		local o = Store.ordered("Richest_v1")
		for i = 1, 200 do o:set(tostring(i), i * 10) end -- also 21, 22 and 23, who are here with other numbers
		o:set("13", 99999) -- this name cannot be found
		o:set("21", 88888) -- Ann had much more once
		run(Config.SAVE.boards + 20)
		local r = rows("Richest")
		t.equal(#r, 8); t.equal(r[1], { "N200", 2000 })
		local seen = {}
		for _, q in r do t.no(seen[q[1]], q[1] .. " twice"); seen[q[1]] = true end
		t.equal({ seen.N13, seen.N21, seen.Ann }, { nil, nil, true })
	end)
	t.test("a name is asked for once", function()
		local n = 0; for _, id in asked do if id == "200" then n += 1 end end
		run(Config.SAVE.boards * 3)
		local m = 0; for _, id in asked do if id == "200" then m += 1 end end
		t.equal(n, 1); t.equal(m, 1)
	end)
	t.test("his numbers are written, and when he leaves", function()
		local _, top = Store.ordered("Eyes_v1"):top(8); t.equal(top, { { "21", 70 }, { "22", 70 } })
		Profiles.get(ben).eye = 333; Profiles.leave(ben)
		local _, after = Store.ordered("Eyes_v1"):top(8); t.equal(after[1], { "22", 333 })
	end)
	t.test("somebody without his saved game changes nothing", function()
		local eve = new("Eve", 77, { coins = 5e6, eye = 9999 })
		local safe = Profiles.safe; Profiles.safe = function(p) return p ~= eve and safe(p) end
		run(Config.SAVE.boards + 10)
		t.no(string.find(game:GetService("HttpService"):JSONEncode(rows("Richest")), "Eve"))
		Profiles.leave(eve)
		local _, top = Store.ordered("Richest_v1"):top(8); for _, q in top do t.no(q[1] == "77") end
		Profiles.safe = safe
	end)
	t.test("a store that fails: the next round tries it again", function()
		Store.trouble = function() return "down" end
		Profiles.get(ann).eye = 444; run(Config.SAVE.boards + 5)
		t.equal(rows("Eyes")[1], { "Ann", 444 }, "the board still shows it")
		Store.trouble = nil; run(Config.SAVE.boards + 5)
		local _, top = Store.ordered("Eyes_v1"):top(8); t.equal(top[1], { "21", 444 }); t.equal(Bus.errors, 0)
	end)
	t.test("a full server asks the store seldom enough", function()
		local all = { ann, cat }
		for i = 1, 6 do table.insert(all, new("Full" .. i, 300 + i, { coins = 50 })) end
		table.clear(requests); Store.trouble = function(what) requests[what] = (requests[what] or 0) + 1 end
		for _ = 1, 600 do
			for _, p in all do local d = Profiles.get(p); d.eye += 1; d.coins += 1; d.stats.fooled += 1; d.found["x" .. d.eye] = true end
			run(1)
			if _ % 60 == 0 then t.breathe() end
		end
		t.log("in 10 minutes", requests)
		t.ok(requests.set <= 10 * 20, "writes. Allowed are 70 a minute, for everything"); t.ok(requests.top <= 10 * 3, "reads. Allowed are 21 a minute")
	end)
	local function headline() return live:GetAttribute("Headline") end
	t.test("the newspaper: the biggest news wins", function()
		Bus.fire("phase", "Shop", 0, 1)
		Bus.fire("fooled", ann, {}, 1); t.equal(headline(), "WHO SPOTS THE FIRST FAKE?")
		Bus.fire("fooled", ann, {}, 4); t.equal(headline(), "ANN FOOLED 4 BIDDERS!")
		Bus.fire("caught", cat, { fake = { tier = "Perfect" } }, "customer"); t.equal(headline(), "ANN FOOLED 4 BIDDERS!", "smaller")
		Bus.fire("sold", cat, {}, 12300, "auction"); t.equal(headline(), "CAT GOT $12.3K TONIGHT!")
		Bus.fire("claimed", ann, {}, "odd"); t.equal(headline(), "CAT GOT $12.3K TONIGHT!")
		Bus.fire("phase", "Shop", 0, 2); Bus.fire("claimed", ann, {}, "odd"); t.equal(headline(), "CAT GOT $12.3K TONIGHT!")
		Bus.fire("phase", "Shop", 0, 3); Bus.fire("claimed", ann, {}, "odd"); t.equal(headline(), "ANN FOUND A TREASURE!", "two days later")
		Bus.fire("bought", cat, { id = "machinoman", fake = { tier = "Good" } }, 5, "auction"); t.equal(headline(), "ANN FOUND A TREASURE!", "nobody is laughed at")
		Bus.fire("bought", cat, { id = "machinoman" }, 5, "auction"); t.equal(headline(), "CAT WON A MYTHIC!")
		Bus.fire("rank", ann, 5); t.equal(headline(), "CAT WON A MYTHIC!")
	end)
	t.test("the newspaper: no name beside something that was lost, and nothing about what a fake has brought", function()
		Bus.fire("phase", "Shop", 0, 6); Bus.fire("fooled", ann, {}, 2); t.equal(headline(), "ANN FOOLED 2 BIDDERS!")
		Bus.fire("phase", "Shop", 0, 8) -- two days later: now everything that is news at all is bigger
		local dear = { id = "machinoman", state = "fake", fake = { tier = "Good" } }
		for what, fire in {
			["his first own fake, that all computer bidders believe"] = function() Bus.fire("sold", ann, dear, 90000, "auction") end,
			["he has bought a fake"] = function() Bus.fire("bought", cat, dear, 90000, "auction") end,
			["an angry buyer"] = function() Bus.fire("returned", ann, dear, 90000) end, ["a shopper laughed"] = function() Bus.fire("laughed", ann, dear, 90000) end,
			["a wrong call"] = function() Bus.fire("called", ann, false, dear, "lot") end, ["a wrong guess"] = function() Bus.fire("card", ann, false, 7, 1) end,
		} do fire(); t.equal(headline(), "ANN FOOLED 2 BIDDERS!", what) end
		Bus.fire("sold", ann, { id = "machinoman" }, 90000, "auction"); t.equal(headline(), "ANN GOT $90K TONIGHT!", "a real one is news")
	end)
	t.test("every name fits", function()
		for i, name in { "WWWWWWWWWWWWWWWWWWWW", "", "Zoë-Łukasz-Žofie-Ünal", "日本語の名前日本語の名前日本語の名前", "\xff\xfe" } do
			local p = Fake.player(name, 900 + i)
			for d, fire in { function() Bus.fire("rank", p, 3) end, function() Bus.fire("fooled", p, {}, 12) end, function() Bus.fire("sold", p, {}, 1234567, "auction") end, function() Bus.fire("claimed", p, {}, "odd") end } do
				Bus.fire("phase", "Shop", 0, 100 * i + 10 * d); fire()
				local h = headline()
				t.ok(utf8.len(h) and utf8.len(h) <= 30, h)
				if name == "" or not utf8.len(name) then t.equal(string.sub(h, 1, 8), "SOMEBODY") end
			end
		end
		t.log("the last one", headline())
	end)
	t.test("the server closes: no boards any more", function()
		table.clear(requests); Store.trouble = function(what) requests[what] = (requests[what] or 0) + 1 end
		Bus.fire("closing")
		for p in table.clone(Profiles.all()) do Profiles.get(p).eye += 5; Profiles.leave(p) end
		t.equal(requests.set, nil)
	end)
end
