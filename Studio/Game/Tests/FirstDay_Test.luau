-- The first day as a new player lives it: he does only what the sentence says and presses only what the hand points at. The real server on one side, the real windows on the other.
-- The time of the server runs faster than ours
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Device = require(script.Parent.Device)

return function(t)
	local Config, Net, Store = require(Game.Config), require(Game.Net), require(Server.Store)
	local d = Device.new(t, { screens = { "Counter", "Stock", "Item", "Auction" }, start = "all" })
	local me, Ui, State, Screens, Profiles = d.me, d.Ui, d.State, d.Screens, d.m.Profiles
	local Arrow, Hud, Prompts, Folk = require(Client.Arrow), require(Client.Hud), require(Client.Prompts), require(Client.Folk)
	local hand, place, floats, chosen -- the button under the hand, the place under the big arrow, the buttons in the market, where a controller starts
	function Arrow.ui(gui) hand = gui end
	function Arrow.world(x) place = x end
	function Arrow.off() hand, place = nil, nil end
	function Hud.only() end
	function Prompts.only(list) floats = list end
	function Ui.choose(b) chosen = b end
	require(Client.Inspector).ready = function() return true end
	local Counter, Auction = Screens.get("Counter"), Screens.get("Auction")
	Counter.drawer = d.drawer
	State.on("deal", function(v) if v then local x = Instance.new("Model"); x.Name = v.key; x.Parent = d.drawer end end) -- the thing lies on the mat
	Counter.start(); Auction.start(); require(Client.Tutorial).start()

	---------------------------------------------------------------- the player
	local function words() local x = Ui.home:FindFirstChild("Tutorial", true); x = x and x:FindFirstChild("Hint", true); return x and x.Visible and x:FindFirstChildWhichIsA("TextLabel").Text or "" end
	local function float(name) t.ok(table.find(floats, name), "the button " .. name .. " is not there in the market") end
	local function stall() -- the first thing on a stall that he can pay
		for _, s in game:GetService("ReplicatedStorage").Live.Stalls:GetChildren() do for _, q in s:GetChildren() do
			if q:GetAttribute("Id") and not q:GetAttribute("Sold") and q:GetAttribute("Price") <= State.me.coins and State.ask("stall", { stall = s.Name, slot = tonumber(q.Name) }) then return end
		end end
	end
	local how -- { call = "real" / "fake" / nil, keep = he puts the card into the back room first }
	local ACTS = { -- what stands in the sentence -> what he does. Everything else shows the hand
		{ "Tap SERVE!", function() float("serve"); t.ok(Folk.waiting(State.me.plot), "somebody stands there"); t.ok(State.ask("serve")) end },
		{ "Put your card on the shelf!", function() float("shelf"); t.ok(place, "an arrow over the shelf"); d.open("Stock") end },

		{ "Pick something!", function() float("stall"); stall() end },
		{ "Is all of it right?", function() if Counter.parts.buy.on then d.press(Counter.parts.buy) end end },
		{ "Then say REAL or FAKE!", function() if how.call then d.press(Auction.parts[how.call]) end end },
	}
	local log -- every sentence once
	local function live(seconds, fast, till) -- until till() is true, at most so many seconds of the server
		local stop, last, late, said, gone = d.now + seconds, os.clock(), 0, nil, 0
		while not till() do
			task.wait(); t.breathe()
			local dt = math.min(os.clock() - last, 0.25) -- when Studio stood still, the day did too
			last = os.clock()
			local lot = State.lot
			dt *= lot and lot.stage == "bid" and not State.lotMe.mine and 1.5 or fast
			d.run(dt)
			if d.now > stop then t.ok(false, "he is stuck at: " .. words()) return end
			local text = words()
			if text ~= said then said, late = text, os.clock() + 0.8; if text ~= "" then table.insert(log, text) end end -- a child reads first
			if os.clock() < late then continue end
			late = os.clock() + 0.5
			local card = Ui.home:FindFirstChild("Tutorial", true)
			card = card and card:FindFirstChild("Card", true)
			if card and Ui.seen(card) then d.press(chosen) continue end -- the way into the small auction
			if hand then
				local b = d.buttons[hand]
				t.ok(b, "the hand points at something that is no button: " .. text)
				if not Ui.seen(hand) then -- while a window opens or closes that is fine
					gone += 1
					if gone > 3 then t.ok(false, "the hand points at a button that is not there: " .. text) return end
					continue
				end
				gone = 0
				if b == Counter.parts.normal and how.keep then b = Counter.parts.next end
				if b.on then d.press(b) end
				continue
			end
			for _, q in ACTS do if string.find(text, q[1], 1, true) then q[2]() end end
		end
	end
	local function comes(done) -- a new device: so many steps are done already
		local data = Profiles.new()
		data.tut = done
		if Profiles.get(me) then Profiles.leave(me) end
		Screens.close()
		Store.open("Players_v1"):update("User_" .. me.UserId, function() return data end)
		return data
	end
	local function hello() -- he joins, and his device gets everything new
		Profiles.enter(me)
		local _, all = Net.ask("hello")
		State.items = all.items
		for _, k in { "me", "deal", "lot", "lotMe" } do State.set(k, all[k] or nil) end
		State.set("tut", all.tut)
	end
	local function learned() return Profiles.get(me).tut >= Config.LEARNED end
	local function heard(text) for _, x in log do if string.find(x, text, 1, true) then return true end end return false end

	---------------------------------------------------------------- the days
	t.test("he follows the hand from the first customer to the small auction, and calls the fake", function()
		how, log = { call = "fake" }, {}
		live(420, 5, learned)
		t.ok(learned()); t.equal(d.big[#d.big].title, "WELL DONE!"); t.equal(me:GetAttribute("Learning"), nil)
		for _, text in { "Count its eyes", "Now stamp it", "You get a reward", "Then it is real. Buy it!", "Choose a price", "Watch the shelf", "does it look like new", "It got cheaper", "YOU are the customer", "Tap READY!", "do not bid", "Fool them!", "Shh!" } do t.ok(heard(text), "he never read: " .. text) end
		t.ok(Profiles.get(me).coins > 0); t.log("coins after the first day", Profiles.get(me).coins)
		t.equal({ words(), hand, place }, { "", nil, nil }, "nothing of it is left")
	end)
	t.test("he keeps the card, leaves and comes back, and he believes in the fake", function()
		comes(1); hello()
		how, log = { call = "real", keep = true }, {}
		live(120, 5, function() return heard("Put your card on the shelf!") end)
		Profiles.leave(me); Screens.close(); hello(); log = {}
		live(420, 5, learned)
		t.ok(learned()); t.ok(heard("Put your card on the shelf!"), "it goes on with his card"); t.ok(heard("Tap your card")); t.ok(heard("Then bid!")); t.ok(heard("Tap GO ON."))
	end)
	t.test("he says nothing in the small auction: nobody waits for him for ever", function()
		comes(4); hello()
		how, log = {}, {}
		live(300, 8, learned)
		t.ok(learned()); t.ok(heard("Not sure?"))
	end)
end
