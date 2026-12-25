-- the stand-ins do what the contract says, so tests that use them mean something
-- Stand-ins: Profiles,Stock,Progress,Shops,Models,Forge
local Server = game:GetService("ServerScriptService").Game
return function(t)
	local Bus, Live, Fake = require(Server.Bus), require(Server.Live), require(script.Parent.Fake)
	local Profiles, Stock, Progress, Shops, Models, Forge = require(Server.Profiles), require(Server.Stock), require(Server.Progress), require(Server.Shops), require(Server.Models), require(Server.Forge)
	Models.off = true
	Live.start()
	Profiles.start(); Stock.start(); Progress.start(); Shops.start()
	local ann = Fake.player("Ann")
	Profiles.enter(ann)
	t.test("coins", function()
		t.equal(Stock.coins(ann), 300)
		t.ok(Stock.pay(ann, 100)); t.no(Stock.pay(ann, 201)); t.ok(Stock.hold(ann, "a", 150)); t.equal(Stock.coins(ann), 50); t.equal(Stock.all(ann), 200)
		t.no(Stock.pay(ann, 51)); t.no(Stock.hold(ann, "b", 51)); t.ok(Stock.hold(ann, "a", 200)); t.ok(Stock.hold(ann, "a", nil)); t.equal(Stock.fine(ann, 500), 200)
	end)
	t.test("items", function()
		local item = Stock.add(ann, Forge.make(Random.new(1), { id = "boltbot", fake = true }))
		t.equal(Stock.free(ann), 7); t.equal(Stock.slot(ann), 1)
		t.ok(Stock.move(ann, item.uid, 1, 90)); t.equal(Stock.slot(ann), 2); t.equal(Stock.free(ann), 8)
		t.equal(Fake.secret(Stock.view(item)), nil)
		t.equal(Stock.remove(ann, item.uid), item); t.no(Stock.get(ann, item.uid))
	end)
	t.test("hello", function() t.equal(Bus.helloFor(ann).me.plot, 1) end)
	t.test("gone", function() Profiles.leave(ann); t.equal(Shops.owner(1), nil); t.equal(Profiles.get(ann), nil) end)
	t.equal(Bus.errors, 0)
end
