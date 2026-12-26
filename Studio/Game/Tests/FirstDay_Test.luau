-- The first visit as a new player lives it, from the first customer to the end of his first real auction. He reads slowly, does only what the hand shows, and waits where nothing shows him anything (Child.luau).
-- The real server on one side, the real windows on the other. The time of the server runs faster than ours
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local FAST = 5 -- 1 = as long as it really takes: for measuring

return function(t)
	local Child = require(script.Parent.Child)
	local c = Child.new(t, { fast = FAST, seed = 3 })
	local d = c.d
	local Config, Lines, Rules = require(Game.Config), require(Game.Lines), require(Game.Rules)
	local State, Screens, Profiles, Stock = d.State, d.Screens, d.m.Profiles, d.m.Stock
	local L, H = Lines.lesson, Lines.hints
	local function data() return Profiles.get(d.me) end
	local function learned() return data().tut >= Config.LEARNED end
	local function start(text) return string.split(text, "{")[1] end -- the part before the numbers
	local function reads(list, from) -- he has read all of them, in this order
		local at = 0
		for _, key in list do
			local text = start(from[key])
			local found
			for i = at + 1, #c.log do if string.find(c.log[i], text, 1, true) == 1 then found = i break end end
			t.ok(found, "he has not read '" .. key .. "' (" .. from[key] .. ") after line " .. at .. " of: " .. table.concat(c.log, " | "))
			at = found
		end
	end
	local clock, marks = d.now, {}
	local function mark(name) table.insert(marks, string.format("%s %d s", name, d.now - clock)); clock = d.now end

	t.test("three short lessons, only by following the hand", function()
		t.ok(d.me:GetAttribute("Learning"), "he is learning"); t.equal(data().coins, Config.START.coins)
		c:live(240, function() return data().tut >= 1 end); mark("robot")
		c:live(240, function() return data().tut >= 2 end); mark("card")
		c:live(400, learned); mark("small auction")
		reads({ "serve", "count", "wrong", "stamp", "send", "buy", "price", "watch", "profit", "look", "real", "ready", "bid", "own", "shh" }, L)
		t.no(d.me:GetAttribute("Learning")); t.equal(data().first.lot, 2); t.ok(data().first.gift)
		t.log("coins after the lesson", data().coins, "things", data().items)
		t.ok(data().coins > Config.START.coins + Config.START.gift, "he has more than he began with")
	end)
	t.test("the window at the end: his shop is open", function()
		c:live(60, function() return Screens.now == "Open" end)
		c:live(60, function() return data().first.open end); mark("window")
		t.ok(c.did["OPEN MY SHOP!"], "he pressed the big button")
	end)
	local duck -- the fake that he sends to his first real auction
	t.test("two customers: one cheap because it is old, one fake that he keeps and sends to the auction", function()
		c:live(400, function() return data().first.guests >= 2 end); mark("two customers")
		t.equal(workspace:GetAttribute("Phase"), "Shop", "the clock has waited for him")
		d.run(1) -- the server looks at the clock with its next step
		local left = workspace:GetAttribute("PhaseEnds") - d.now
		t.ok(left <= Config.DAY.SOON + 1 and left > 15, "now it runs, and the bell comes soon: in " .. left .. " seconds")
		c:live(30, function() return State.me.send end)
		duck = State.me.send
		reads({ "worn", "cheaper", "fake", "keep" }, H)
		t.equal(data().items[duck].state, "fake")
	end)
	t.test("the bell rings, and he finds the way to his first real auction", function()
		c:live(Config.DAY.SOON + 60, function() return State.lotMe ~= nil end); mark("until the auction")
	end)
	t.test("his first real auction: his fake goes well, and the game says why", function()
		local coins = data().coins
		c:live(500, function() return data().first.believed end)
		t.ok(data().items[duck].trophy and data().items[duck].fooled > 0, "nobody real was there: his fake is a trophy now, and it has fooled somebody")
		c:live(500, function() return data().extra.nights >= 1 and State.lot == nil and Screens.now == nil end); mark("auction")
		t.log("coins before and after", coins, data().coins)
	end)
	t.test("nothing of the lesson is left", function()
		c:live(20, function() return c:words() == "" and c:pointing() == nil end)
		t.equal(c.place, nil); t.equal(require(Server.Bus).errors, 0); t.equal(d.secret, nil)
	end)
	t.log("how long", marks)
	t.log("what he read and pressed, and when", c:diary())
end
