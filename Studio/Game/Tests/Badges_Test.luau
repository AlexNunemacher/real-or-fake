--[[
	The badges of Roblox (Server/Badges): everybody gets each one once, in the moment when he has earned it, and nothing happens as long as they are not made.
]]
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game
return function(t)
	local Fake = require(script.Parent.Fake)
	local Config, Bus, Profiles, Badges = require(Game.Config), require(Server.Bus), require(Server.Profiles), require(Server.Badges)
	local games, owned, given, asked, broken, unread = {}, {}, {}, 0, false, {}
	function Profiles.get(player) return games[player] end
	function Profiles.safe(player) return games[player] ~= nil and not unread[player.Name] end
	function Badges.roblox.owns(player, list)
		asked += 1
		if broken then error("no answer") end
		t.equal(#list, #Config.BADGES)
		return table.clone(owned[player] or {})
	end
	function Badges.roblox.give(player, asset)
		if broken then error("no answer") end
		table.insert(given, player.Name .. " " .. asset)
	end
	local function got() local out = table.clone(given); table.clear(given); return out end
	local function come(name, change)
		local p = Fake.player(name)
		games[p] = Profiles.new()
		if change then change(games[p]) end
		Bus.fire("ready", p, games[p])
		task.wait()
		return p, games[p]
	end

	t.test("the list: every badge can be earned, and its words say how", function()
		local ids, names = {}, {}
		for _, q in Config.BADGES do
			t.no(ids[q.id] or names[q.name], q.id .. " is there twice"); ids[q.id], names[q.name] = true, true
			t.ok(#q.name <= 20 and #q.text <= 60 and q.goal > 0 and q.icon, q.id)
			if q.goal > 1 and q.id ~= "shop" then t.ok(string.find(q.text, tostring(q.goal), 1, true), q.text) end
			if q.id == "shop" then t.equal(q.goal, #Config.SHOP, "the biggest one") end
		end
	end)

	t.test("no badge is made yet: nobody asks Roblox anything", function()
		local was = {}
		for i, q in Config.BADGES do was[i] = q.asset; q.asset = 0 end
		Badges.start()
		come("Zoe", function(data) data.first.open, data.shop = true, 4 end)
		t.equal(asked, 0); t.equal(got(), {})
		for i, q in Config.BADGES do q.asset = 100 + i end -- open 101, caught 102, fooled 103, card 104, shop 105
		Badges.start()
	end)

	t.test("one after the other, each in the moment when he has earned it, and only once", function()
		local ann, data = come("Ann")
		t.equal(got(), {}, "a new player has none")
		data.stats.caught = 1; Bus.fire("caught", ann, {}, "counter"); t.equal(got(), {}, "one fake is not enough")
		data.first.open = true; Bus.fire("open", ann); t.equal(got(), { "Ann 101" })
		Bus.fire("open", ann); t.equal(got(), {}, "only once")
		data.stats.caught = 9; Bus.fire("caught", ann, {}, "counter"); t.equal(got(), {})
		data.stats.caught = 10; Bus.fire("caught", ann, {}, "counter"); t.equal(got(), { "Ann 102" })
		data.stats.fooled = 3; Bus.fire("fooled", ann, {}, 3); t.equal(got(), { "Ann 103" })
		data.card.full = 1; Bus.fire("card", ann, true, 7, 1); t.equal(got(), { "Ann 104" })
		data.shop = 3; Bus.fire("level", ann, 3); t.equal(got(), {})
		data.shop = 4; Bus.fire("level", ann, 4); t.equal(got(), { "Ann 105" })
		for _, event in { "caught", "fooled", "card", "level", "open" } do Bus.fire(event, ann) end; t.equal(got(), {})
	end)

	t.test("somebody who has earned some before they were made gets them when he comes. What he has already is not given again", function()
		come("Ben", function(data) data.first.open, data.stats.caught, data.stats.fooled = true, 50, 7 end)
		local list = got(); table.sort(list); t.equal(list, { "Ben 101", "Ben 102", "Ben 103" })
		local cat = Fake.player("Cat")
		owned[cat], games[cat] = { [101] = true, [103] = true }, Profiles.new()
		games[cat].first.open, games[cat].stats.caught, games[cat].stats.fooled = true, 50, 7
		Bus.fire("ready", cat, games[cat]); task.wait(); t.equal(got(), { "Cat 102" })
	end)

	t.test("his saved game could not be read, so the server has made one up in which the lesson is over: that one earns nothing", function()
		unread.Fay = true
		local before = asked
		local fay = come("Fay", function(data) data.first.open, data.stats.caught = true, 50 end); t.equal(got(), {}); t.equal(asked, before)
		Bus.fire("caught", fay, {}, "counter"); t.equal(got(), {})
	end)

	t.test("what Roblox itself is asked, and what counts as a no", function()
		local answer = true
		local service = {
			AwardBadgeAsync = function(_, user, asset) t.equal({ user, asset }, { 7, 101 }); return answer end,
			GetUserBadgesAsync = function(_, user, list) t.equal({ user, list }, { 7, { 101, 102 } }); return { { BadgeId = 102, AwardedDate = 0 } } end,
		}
		local fn = assert(loadstring("local game, script, require = ...; " .. t.text(Server.Badges), "Badges"))
		local real, him = fn({ GetService = function(_, name) return name == "BadgeService" and service or game:GetService(name) end }, Server.Badges, require).roblox, { UserId = 7 }
		t.equal(real.owns(him, { 101, 102 }), { [102] = true })
		real.give(him, 101)
		answer = false; t.throws(function() real.give(him, 101) end, "not given: then it is tried again, and the log says so")
	end)

	t.test("Roblox does not answer, or he goes home: the game goes on", function()
		broken = true
		local dan, data = come("Dan", function(data) data.first.open = true end)
		Bus.fire("caught", dan, {}, "counter"); t.equal(got(), {})
		Bus.fire("leaving", dan, data); games[dan] = nil
		broken = false
		local eva, his = come("Eva", function(q) q.first.open = true end); t.equal(got(), { "Eva 101" })
		Bus.fire("leaving", eva, his); games[eva] = nil
		Bus.fire("caught", eva, {}, "counter"); t.equal(got(), {}, "he is gone")
	end)

	t.test("nobody listens to an event that does not exist, and the saved game has everything that is counted", function()
		local data = Profiles.new()
		t.equal({ data.first.open, data.stats.caught, data.stats.fooled, data.card.full, data.shop }, { false, 0, 0, 0, 1 })
		for event, file in { caught = "Desk", fooled = "Auction", card = "Daily", level = "Shops", open = "Tutorial" } do t.ok(string.find(t.text(Server[file]), 'Bus.fire("' .. event .. '"', 1, true), event .. " comes from " .. file) end
	end)
end
