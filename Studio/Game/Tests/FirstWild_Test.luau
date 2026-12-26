-- The first visit goes wrong: he leaves in the middle and comes back, says nothing, says the wrong thing, wants no lesson at all, or presses whatever he sees. He never gets stuck, and nothing pays twice
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game

return function(t)
	local Child = require(script.Parent.Child)
	local c = Child.new(t, { fast = 8, seed = 7 })
	local d = c.d
	local Config, Lines, Rules = require(Game.Config), require(Game.Lines), require(Game.Rules)
	local State, Screens, Profiles, Stock = d.State, d.Screens, d.m.Profiles, d.m.Stock
	local L = Lines.lesson
	local function data() return Profiles.get(d.me) end
	local function learned() return data().tut >= Config.LEARNED end
	local function rich() local n = data().coins; for _, item in data().items do n += Rules.worth(item) end return n end
	local function anew(done) -- a player who has done so many steps
		c.log, c.did, c.how = {}, {}, {}
		c:again(function() local x = Profiles.new(); x.tut = done or 0; return x end)
	end
	local best -- so much somebody has at most who never leaves

	t.test("he does all of it without a break", function()
		c:live(600, learned)
		best = rich()
		t.log("coins and things after the lesson", best)
	end)
	t.test("he leaves again and again and always goes on where he was, and nothing pays twice", function()
		anew(0)
		local lines, left = 0, 0
		c:live(1500, function()
			if #c.log > lines then
				lines = #c.log
				if left < 9 and not learned() and c.rng:NextNumber() < 0.3 then left += 1; local tut, lot = data().tut, data().first.lot; c:again(); t.equal(data().tut, tut); t.equal(data().first.lot, lot) end
			end
			return learned()
		end)
		t.ok(left >= 5, "he has left only " .. left .. " times")
		t.log("left", left, "coins and things", rich())
		t.ok(rich() <= best + 60, "he has " .. rich() .. ", somebody who stays has " .. best)
		t.ok(data().first.gift); t.equal(data().first.lot, 2)
	end)
	for _, call in { "none", "fake" } do
		t.test("the small auction, he calls " .. call, function()
			anew(2); c.how.call = call
			c:live(600, learned)
			t.ok(c:heard(call == "none" and L.silent or L.out), table.concat(c.log, " | "))
		end)
	end
	t.test("he wants no lesson", function()
		anew(0)
		c:live(60, function() return c:heard(L.serve) end)
		for step = 0, 2 do
			anew(step)
			c:live(60, function() return c:words() ~= "" or c.d.State.lot ~= nil or c.chosen ~= nil and d.Ui.seen(c.chosen.gui) end)
			t.ok(State.ask("tut", { act = "skip" }), "step " .. step); d.run(1)
			t.ok(learned()); t.equal(data().coins, Config.START.coins + Config.START.gift, "the present, once")
			t.no(d.me:GetAttribute("Learning"))
		end
	end)
	t.test("he presses whatever he sees", function()
		for seed = 1, 3 do
			anew(0); c.rng = Random.new(seed); c.how.wild = 0.45
			c:live(1500, learned)
			t.ok(data().coins >= 0); t.log("wild " .. seed, rich())
		end
	end)
	t.test("no error anywhere, and no secret on the way", function()
		t.equal(require(Server.Bus).errors, 0); t.equal(d.secret, nil)
	end)
end
