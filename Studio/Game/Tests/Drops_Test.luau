-- tests of the weekly drop: Rules.drops, Server/Drops, the newspaper, the Fake of the Day and the Guidebook on the day a new family comes
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game

return function(t)
	local Config, Catalog, Rules, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Net)
	local Bus, Profiles, Drops, Forge, Live = require(Server.Bus), require(Server.Profiles), require(Server.Drops), require(Server.Forge), require(Server.Live)
	local begin, plan = table.clone(Catalog.launch), Config.DROPS
	local FRIDAY = Rules.dropDay("2027-01-15")
	local function fresh(dates) -- as in a new server: only what is in the game from the beginning
		table.clear(Catalog.launch)
		for _, q in Catalog.items do q.launch = false end
		for i, id in begin do Catalog.launch[i] = id; Catalog.items[id].launch = true end
		Config.DROPS = {}
		for i, q in plan do Config.DROPS[i] = { family = q.family, date = dates and dates[i] or false } end
	end
	local function on(day, seconds) Profiles.time = function() return day * 86400 + (seconds or 0) end end

	t.test("the plan in Config is good", function()
		local last = 0
		for _, q in plan do
			t.ok(Catalog.families[q.family], "nobody knows the family " .. tostring(q.family))
			for _, id in Catalog.families[q.family] do t.no(table.find(begin, id), id .. " is in the game already") end
			if q.date then
				local day = Rules.dropDay(q.date)
				t.ok(day > last, q.family .. ": the dates have to go up"); last = day
			end
		end
		t.equal(#begin + 17, #Catalog.order, "every thing is in the game or comes one day")
		local known = {}
		for _, list in Config.STALL.families do for _, f in list do known[f] = true end end
		for _, q in plan do t.ok(known[q.family], q.family .. " lies on no stall") end
	end)
	t.test("dates", function()
		t.equal(Rules.dropDay("1970-01-02"), 1); t.equal(Rules.dropDay(false), nil)
		t.equal(FRIDAY * 86400, DateTime.fromUniversalTime(2027, 1, 15).UnixTimestamp)
	end)
	t.test("no dates: nothing changes", function()
		fresh()
		t.equal(Rules.drops(FRIDAY + 9999), nil)
		t.equal(Catalog.launch, begin)
	end)
	t.test("a family comes on its day and stays", function()
		fresh({ "2027-01-15", "2027-01-22" })
		t.equal(Rules.drops(FRIDAY - 1), nil); t.equal(#Catalog.launch, #begin)
		t.equal({ Rules.drops(FRIDAY) }, { "Teddies", 0 }); t.equal(#Catalog.launch, #begin + 4)
		for _, id in Catalog.families.Teddies do t.ok(Catalog.items[id].launch, id) end
		t.equal({ Rules.drops(FRIDAY) }, { "Teddies", 0 }); t.equal(#Catalog.launch, #begin + 4, "twice is the same as once")
		t.equal({ Rules.drops(FRIDAY + 6) }, { "Teddies", 6 })
		t.equal({ Rules.drops(FRIDAY + 7) }, { "Cameras", 0 }); t.equal(#Catalog.launch, #begin + 8)
		local grown = table.clone(Catalog.launch)
		fresh({ "2027-01-15", "2027-01-22" })
		Rules.drops(FRIDAY + 30)
		t.equal(Catalog.launch, grown, "a server that starts later has the same list, or the Fake of the Day would be another one")
	end)
	t.test("a collection of that family has to be found first", function()
		fresh({ "2027-01-15" })
		Rules.drops(FRIDAY)
		t.no(Rules.familyDone({}, "Teddies"))
		local all = {}
		for _, id in Catalog.families.Teddies do all[id] = true end
		t.ok(Rules.familyDone(all, "Teddies"))
	end)
	t.test("it comes while people are playing", function()
		fresh({ "2027-01-15" })
		local heard = {}
		local stop = Bus.on("drop", function(family) table.insert(heard, family) end)
		on(FRIDAY - 1, 86398)
		Drops.start()
		t.equal(workspace:GetAttribute("Drops"), FRIDAY - 1); t.equal(Drops.news(), nil)
		table.clear(Net.log)
		Drops.step(); t.equal(heard, {}); t.equal(#Net.log, 0)
		on(FRIDAY)
		Drops.step(); Drops.step()
		t.equal(heard, { "Teddies" }); t.equal(workspace:GetAttribute("Drops"), FRIDAY); t.equal(Drops.news(), "NEW: TEDDIES!")
		t.equal(#Net.log, 1); t.equal({ Net.log[1][1], Net.log[1][2], Net.log[1][3].text }, { "all", "toast", "New in the market: Teddies!" })
		on(FRIDAY + 1); Drops.step()
		t.equal(heard, { "Teddies" }, "only once"); t.equal(#Net.log, 1); t.equal(Drops.news(), "NEW: TEDDIES!")
		on(FRIDAY + 7); Drops.step(); t.equal(Drops.news(), nil, "after a week it is not new any more")
		stop()
	end)
	t.test("everywhere the same Fake of the Day, and the new things come to the shops", function()
		local first, came = {}, {}
		fresh({ "2027-01-15" })
		for d = 0, 60 do Rules.drops(FRIDAY - 5 + d); first[d] = Forge.daily(FRIDAY - 5 + d).id end
		fresh({ "2027-01-15" })
		Rules.drops(FRIDAY + 20)
		for d = 25, 60 do t.equal(Forge.daily(FRIDAY - 5 + d).id, first[d], "day " .. d) end
		for d = 0, 4 do t.ok(table.find(begin, first[d]), "too early: " .. first[d]) end
		fresh({ "2027-01-15" })
		for d = 5, 60 do t.equal(Forge.daily(FRIDAY - 5 + d).id, first[d], "Daily was quicker than Drops, day " .. d) end
		local rng = Random.new(5)
		for _ = 1, 3000 do came[Forge.customer(rng, { level = 1, rank = 1, tools = {} }).id] = true end
		t.ok(came.theodore1902 and came.farnelflyer, "nobody brings a teddy")
	end)
	t.test("the newspaper", function()
		fresh({ "2027-01-15" })
		on(FRIDAY + 2)
		require(Server.Store).memory()
		Drops.start()
		Live.start()
		require(Server.Boards).start()
		t.equal(game:GetService("ReplicatedStorage").Live.Boards:GetAttribute("Headline"), "NEW: TEDDIES!")
		for _, q in plan do t.ok(#("NEW: " .. string.upper(q.family) .. "!") <= 30, q.family .. " is too long for the newspaper") end
	end)
	fresh()
	Config.DROPS = plan
end
