-- the door for testing does what it says, and is shut when nobody plays
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Door, Profiles, Stock, Net, Fake = require(Server.Door), require(Server.Profiles), require(Server.Stock), require(Game.Net), require(script.Parent.Fake)
	local Config = require(Game.Config)
	local Offers = require(Server.Offers)
	function Offers.owns() return false end -- nobody asks Roblox here
	function Offers.policy() return {} end
	Stock.start(); Offers.start(); Profiles.start()
	t.test("nobody is here", function() t.equal(Door.open("coins 5"), "nobody is here") end)
	local ann = Fake.player("Ann")
	Profiles.enter(ann)
	t.test("coins and things", function()
		t.equal(Door.open("coins 700"), "Ann: done"); t.equal(Stock.coins(ann), Config.START.coins + 700)
		Door.open("item boltbot"); Door.open("item winklo Good")
		local real, fake = 0, 0
		for _, item in Stock.items(ann) do if item.fake then fake += 1; t.equal({ item.id, item.fake.tier }, { "winklo", "Good" }) else real += 1; t.equal(item.id, "boltbot") end end
		t.equal({ real, fake }, { 1, 1 })
		t.equal(Door.open("item nothing"), "Ann: there is no such thing"); t.equal(Door.open("item boltbot Super"), "Ann: there is no such thing")
	end)
	t.test("tools", function() Door.open("tools"); for _, q in Config.TOOLS do t.ok(Profiles.get(ann).tools[q.id], q.id) end end)
	t.test("wishes with fields", function()
		local got
		Net.handle("deal", { act = "word", price = "int" }, function(_, data) got = data return true, 5 end)
		t.equal(Door.open('wish deal {"act": "offer", "price": 7}'), "Ann: true 5"); t.equal(got, { act = "offer", price = 7 })
		t.equal(Door.open("wish deal {x"), "Ann: the fields are no JSON")
	end)
	t.test("offers without paying", function()
		t.equal(Door.open("offer coins"), "Ann: there is no such offer"); t.equal(Door.open("offer kit"), "Ann: done"); t.ok(Offers.has(ann, "kit"))
		Door.open("offer thunder"); t.equal(Offers.look(ann, "fx"), "thunder"); Door.open("offer throws5"); t.equal(Profiles.get(ann).extra.throws, 10)
	end)
	t.test("an order nobody knows", function() t.equal(Door.open("fly"), "I do not know: fly") end)
	t.test("shut in Edit", function()
		Door.start()
		workspace:SetAttribute("Do", "coins 1000000"); task.wait(0.1)
		t.equal(Stock.coins(ann), Config.START.coins + 700); workspace:SetAttribute("Do", nil)
	end)
end
