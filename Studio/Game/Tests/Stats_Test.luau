-- what the creator page gets to hear
local Server = game:GetService("ServerScriptService").Game
return function(t)
	local Bus, Stats, Stock, Profiles, Fake = require(Server.Bus), require(Server.Stats), require(Server.Stock), require(Server.Profiles), require(script.Parent.Fake)
	local sent = {}
	Stats.send = function(kind, player, ...) table.insert(sent, { kind, player.Name, ... }) end
	Stock.start(); Stats.start(); Profiles.start()
	local ann = Fake.player("Ann")
	Profiles.enter(ann)
	t.test("the first step", function() t.equal(sent[1], { "LogOnboardingFunnelStepEvent", "Ann", 1, "joined" }) end)
	t.test("coins", function()
		table.clear(sent)
		Stock.earn(ann, 50, "shopper"); Stock.pay(ann, 120, "tool"); t.no(Stock.pay(ann, 9999, "tool"))
		t.equal(#sent, 2)
		t.equal(sent[1], { "LogEconomyEvent", "Ann", Enum.AnalyticsEconomyFlowType.Source, "Coins", 50, 350, "shopper" })
		t.equal(sent[2], { "LogEconomyEvent", "Ann", Enum.AnalyticsEconomyFlowType.Sink, "Coins", 120, 230, "tool" })
	end)
	t.test("talks and calls", function()
		table.clear(sent)
		local fake, real, odd = { id = "boltbot", fake = { tier = "Good" } }, { id = "winklo" }, { id = "winklo", odd = "count" }
		Bus.fire("over", ann, { item = fake, over = { how = "sent" } }); Bus.fire("called", ann, false, real, "lot"); Bus.fire("fooled", ann, fake, 4); Bus.fire("called", ann, true, odd, "daily"); Bus.fire("rank", ann, 2)
		t.equal(sent[1], { "LogCustomEvent", "Ann", "Talk", 1, { CustomField01 = "sent", CustomField02 = "Good", CustomField03 = "Common" } })
		t.equal(sent[2], { "LogCustomEvent", "Ann", "Call", 0, { CustomField01 = "lot", CustomField02 = "real", CustomField03 = "Common" } })
		t.equal(sent[3], { "LogCustomEvent", "Ann", "Fooled", 4, { CustomField01 = "Good", CustomField02 = "Common" } })
		t.equal(sent[4][4], 1); t.equal(sent[4][5].CustomField02, "Factory Error"); t.equal(sent[5], { "LogCustomEvent", "Ann", "Rank", 2, {} })
	end)
	t.test("the evenings, what costs Robux, and who goes home", function()
		table.clear(sent)
		Bus.fire("night", ann, 5); Bus.fire("offer", ann, "kit", "asked")
		t.equal(sent[1], { "LogCustomEvent", "Ann", "Night", 5, {} }); t.equal(sent[2], { "LogCustomEvent", "Ann", "Offer", 1, { CustomField01 = "kit", CustomField02 = "asked" } })
		table.clear(sent); Bus.fire("leaving", ann); t.equal(sent, { { "LogCustomEvent", "Ann", "Left", 0, { CustomField01 = "fine" } } })
		table.clear(sent); Bus.fire("leaving", ann); t.equal(sent, {}, "nobody leaves twice")
		local ben, fake = Fake.player("Ben"), { id = "winklo", fake = { tier = "Good" } }
		for _, how in { "returned", "auction", "customer" } do
			Profiles.enter(ben)
			if how == "returned" then Bus.fire("returned", ben, fake) else Bus.fire("bought", ben, fake, 60, how) end
			table.clear(sent); Profiles.leave(ben)
			t.equal(sent[#sent], { "LogCustomEvent", "Ben", "Left", 0, { CustomField01 = how == "customer" and "fine" or "fooled" } }, how) -- from a customer he does not know it yet
		end
	end)
	t.equal(Bus.errors, 0)
end
