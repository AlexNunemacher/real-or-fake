-- What a player sees while he walks around: the bar at the top, the big buttons, the goal, the small messages, and the buttons that float over the things in the market.
-- The real server and the real map. Nobody walks here, so the engine shows no button: we look if it would be switched on
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Device = require(script.Parent.Device)

return function(t)
	local Config, Catalog, Rules, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Net)
	local d = Device.new(t, { screens = { "Counter", "Stock", "Item", "Settings", "Book", "Tonight", "Upgrade", "Tools", "Offers" }, start = "all" })
	local me, Ui, State, Screens, Toasts, m = d.me, d.Ui, d.State, d.Screens, d.Toasts, d.m
	local Hud, Prompts, Folk, Line = require(Client.Hud), require(Client.Prompts), require(Client.Folk), require(Client.Line)
	local fooled, mythics = require(Client.World).fooled, require(Client.World).mythics
	local data = m.Profiles.get(me)
	data.tut = Config.LEARNED; me:SetAttribute("Learning", nil) -- he has finished his first day
	Hud.start(); Toasts.start(); Prompts.start()
	local p = Hud.parts
	local function words(gui) for _, x in gui:GetDescendants() do if x:IsA("TextLabel") and x.Text ~= "" then return x.Text end end return "" end
	local function toasts()
		local out = {}
		for _, x in Ui.home.Toasts:GetDescendants() do if x.Name == "Toast" and x.Visible then table.insert(out, x) end end
		return out
	end
	local function send(name, v) Net.send(me, name, v) end
	local dice = Random.new(3)
	local function gets(id) -- something new for his back room
		local item = require(Server.Forge).make(dice, { id = id, fake = false, wear = false })
		item.at = "back"
		m.Stock.add(me, item)
	end
	local function quiet() d.soon(function() return #toasts() == 0 end, "all messages are gone", 8) end

	---------------------------------------------------------------- the bar and the big buttons
	t.test("coins and stars are those of his saved game", function()
		t.equal(words(p.coins), Rules.short(data.coins))
		m.Stock.earn(me, 23456, "test")
		d.soon(function() return words(p.coins) == Rules.short(data.coins) end, "the number has counted up")
		t.equal(words(p.coins), "$23.7K")
		send("me", { rep = 70 }); task.wait()
		local full = 0
		for i = 1, 5 do full += p.stars:FindFirstChild("Cut" .. i, true).Size.X.Offset / 26 end
		t.near(full, 3.5, 0.01)
	end)
	t.test("the clock says what time it is in every part of the day", function()
		local label = {}
		for _, x in p.clock:GetDescendants() do if x:IsA("TextLabel") then table.insert(label, x) end end
		workspace:SetAttribute("NextAuction", d.now + 95)
		State.ends = d.now + 12
		for _, q in { { "Shop", "AUCTION IN", "1:35" }, { "Bell", "BELL!", "0:12" }, { "Results", "RESULTS", "0:12" } } do
			State.set("phase", q[1])
			d.soon(function() return label[1].Text == q[2] and label[2].Text == q[3] end, q[1])
		end
		State.set("phase", "Auction")
		State.lot = { stage = "wait", ends = d.now + 30, n = 1, of = 8 }
		d.soon(function() return label[1].Text == "TAKE PART!" and label[2].Text == "0:30" end, "nobody is there yet")
		State.lot = { stage = "bid", ends = d.now + 9, n = 3, of = 8 }
		d.soon(function() return label[1].Text == "AUCTION" and label[2].Text == "3 / 8" end, "the third thing")
		State.lot = nil
		State.set("phase", "Shop")
	end)
	t.test("every goal leads to the place where he can do it", function()
		for _, q in { { "stock", "Stock" }, { "upgrade", "Upgrade" }, { "book", "Book" }, { "tonight", "Tonight" }, { "daily", nil, { to = "daily" } }, { "tools", nil, { to = "tools" } } } do
			d.quiet()
			send("me", { goal = { text = "Do it: " .. q[1], icon = "star", go = q[1], have = 3, need = 4 } })
			task.wait(0.15)
			d.press(p.goal); task.wait(0.05)
			t.equal(Screens.now, q[2], q[1])
			t.equal(d.wishes("go")[1], q[3], q[1])
			Screens.close(); task.wait(0.2)
		end
		send("me", { goal = false }); task.wait()
		t.no(p.goal.gui.Visible, "no goal, no button")
	end)
	t.test("the goals of the server fit on the button and have a picture", function()
		local seen = 0
		local function look()
			local goal = m.Progress.goal(me)
			if not goal then return end
			seen += 1
			t.ok(#goal.text <= 44, goal.text); t.ok(Ui.ICONS[goal.icon], "no picture: " .. goal.icon)
			t.ok(table.find({ "stock", "daily", "tools", "upgrade", "book", "tonight", "stand" }, goal.go), "nobody knows this way: " .. tostring(goal.go))
		end
		look()
		data.daily = { day = m.Profiles.time() // 86400 }
		for _, tool in Config.TOOLS do look(); data.tools[tool.id] = true end
		for shop = 1, #Config.SHOP do data.shop = shop; look() end
		local eye, special = data.eye, workspace:GetAttribute("Special")
		data.eye = Config.RANKS[#Config.RANKS].at; workspace:SetAttribute("Special", nil)
		look(); t.equal(m.Progress.goal(me).text, "Find all collectibles!", "the last one of all")
		t.ok(seen > #Config.TOOLS + #Config.SHOP, "all of them were there")
		data.shop, data.eye = 1, eye; workspace:SetAttribute("Special", special)
	end)
	t.test("the red number counts what lies in the back room", function()
		local dot = p.stock.gui:FindFirstChild("Dot")
		t.no(dot.Visible)
		gets("winklo"); gets("boltbot"); task.wait()
		t.ok(dot.Visible); t.equal(words(dot), "2")
	end)
	t.test("AUCTION: first his thing for tonight, after that the stand", function()
		State.set("phase", "Shop"); d.quiet()
		Hud.auction(); task.wait(); t.equal(Screens.now, "Tonight"); Screens.close()
		State.set("phase", "Bell")
		Hud.auction(); task.wait(); t.equal(Screens.now, "Tonight", "he has not sent anything yet"); Screens.close()
		t.equal(#d.wishes("stand"), 0)
		for _, v in State.items do v.ran = true end
		Hud.auction(); task.wait(); t.equal(#d.wishes("stand"), 1); t.equal(Screens.now, nil, "nothing of his can go, everybody has seen it")
		for _, v in State.items do v.ran = nil end
		d.quiet(); send("me", { send = "u1" }); task.wait()
		Hud.auction(); task.wait(); t.equal(#d.wishes("stand"), 1); t.equal(Screens.now, nil)
		send("me", { send = false }); State.set("phase", "Shop")
	end)
	t.test("during his first day he sees only the buttons he needs", function()
		Hud.only({ "stock" })
		for _, name in { "stock", "book", "extras", "auction", "shop", "gear" } do t.equal(p[name].gui.Visible, name == "stock", name) end
		Hud.only(nil)
		for _, name in { "stock", "book", "extras", "auction", "gear" } do t.ok(p[name].gui.Visible, name) end
	end)

	---------------------------------------------------------------- the small messages
	t.test("never more than three messages, and never the same one twice", function()
		quiet()
		for _ = 1, 3 do State.say("The same words") end
		task.wait(); t.equal(#toasts(), 1)
		for i = 1, 6 do State.say("Number " .. i) end
		task.wait(0.4); t.equal(#toasts(), 3)
		quiet()
	end)
	t.test("a fake came back: one tap shows what was wrong with it, but not in the middle of a talk", function()
		local uid = next(State.items)
		send("back", { id = State.items[uid].id, uid = uid, price = 50 }); task.wait()
		local tap = toasts()[1]:FindFirstChild("Tap", true)
		t.ok(tap, "it can be tapped"); t.ok(string.find(words(toasts()[1]), "Tap to see why!", 1, true))
		quiet()
		local busy = Screens.busy
		function Screens.busy() return true end
		send("back", { id = State.items[uid].id, uid = uid, price = 50 }); task.wait()
		t.no(toasts()[1]:FindFirstChild("Tap", true)); t.no(string.find(words(toasts()[1]), "Tap", 1, true))
		Screens.busy = busy
	end)
	t.test("he hears once that saving does not work, and once that it works again", function()
		quiet()
		send("me", { safe = true }); task.wait(); t.equal(#toasts(), 0, "nothing new")
		send("me", { safe = false }); send("me", { safe = false }); task.wait(); t.equal(#toasts(), 1)
		send("me", { safe = true }); task.wait(); t.equal(#toasts(), 2)
	end)

	t.test("new in the Guidebook: this waits for everything else, also for what comes a moment later, and never two of them stand there together", function()
		quiet()
		local ONE, TWO = "New in your Guidebook: Boltbot!", "New in your Guidebook: Winklo!"
		for _, text in { ONE, TWO } do send("toast", { text = text, kind = "good", icon = "guide", later = true }) end
		send("sold", { id = "boltbot", price = 90 })
		local seen = {}
		d.soon(function()
			local now = toasts()
			t.ok(#now <= 1, "two at once")
			if now[1] and seen[#seen] ~= words(now[1]) then table.insert(seen, words(now[1])) end
			return #seen == 3
		end, "all three", 16)
		t.equal(seen, { "Sold: Boltbot for $90", ONE, TWO })
	end)
	t.test("new in the Guidebook, at the auction: first the stamp comes down, then the new Eye Rank, then this", function()
		quiet()
		State.lot, State.lotMe = { stage = "reveal", ends = d.now + 8, n = 1, of = 5 }, {}
		send("toast", { text = "New in your Guidebook: Aibark!", kind = "good", icon = "guide", later = true })
		task.wait(Config.LOT.FALL + 0.2); t.equal(#toasts(), 0, "the stamp is still falling")
		Line.took("rank", 60) -- Device keeps the real big moments off the screen
		State.lot, State.lotMe = nil, nil
		task.wait(1.4); t.equal(#toasts(), 0, "something big stands in the middle")
		Line.took("rank", 0)
		d.soon(function() return #toasts() == 1 end, "now it is its turn", 4)
	end)
	t.test("three things sold while something else is on the screen: one message", function()
		quiet()
		Line.took("rank", 60)
		for _, price in { 90, 60, 90 } do send("sold", { id = "boltbot", price = price }) end
		task.wait(0.3); t.equal(#toasts(), 0)
		Line.took("rank", 0)
		d.soon(function() return #toasts() == 1 end, "now", 4); t.equal(words(toasts()[1]), "3 things sold: $240")
		quiet()
		me:SetAttribute("Learning", true)
		send("sold", { id = "boltbot", price = 90 }); task.wait(0.3); t.equal(#toasts(), 0, "the lesson says it itself")
		me:SetAttribute("Learning", nil)
	end)
	t.test("a new Eye Rank: what it brings, in two short lines", function()
		d.quiet()
		quiet()
		for n = 2, #Config.RANKS do send("rank", { n = n, gift = Config.RANKS[n].gift }) end
		d.soon(function() return #d.big == #Config.RANKS - 1 end, "one after the other", 9)
		for i, q in d.big do
			local r = Config.RANKS[i + 1]
			t.equal({ q.title, q.text, q.color }, { string.upper(r.name) .. "!", "New Eye Rank! You get " .. Rules.money(r.gift) .. "\nand a new stamp color!", r.stamp })
			for line in string.gmatch(q.text, "[^\n]+") do t.ok(#line <= 30, line) end -- wider than that and the letters get small
		end
		d.quiet(); send("rank", { n = 3, gift = 0 }); d.soon(function() return #d.big == 1 end, "and this one", 3); t.equal(d.big[1].text, "New Eye Rank! You get a new stamp color!")
	end)

	---------------------------------------------------------------- what every device writes onto the things of the market
	t.test("FOOLED 7 PEOPLE! floats over the fake on a show stand, and goes away with it", function()
		local live = game:GetService("ReplicatedStorage").Live
		local q = live.Shops[tostring(State.me.plot)]
		local function signs() -- { [name of the place] = the words over it }
			fooled(live)
			local out = {}
			for _, x in Ui.home:GetChildren() do if x.Name == "Fooled" then t.no(out[x.Adornee.Name], "two signs over one stand"); out[x.Adornee.Name] = words(x); t.no(x.AlwaysOnTop) end end
			return out
		end
		t.equal(signs(), {})
		q:SetAttribute("Fooled1", 7); q:SetAttribute("Fooled2", 1); q:SetAttribute("Fooled4", 3) -- a Corner Shop has only two stands
		for _ = 1, 2 do t.equal(signs(), { PedestalSlot_1 = "FOOLED\n7 PEOPLE!", PedestalSlot_2 = "FOOLED\n1 PERSON!" }) end
		q:SetAttribute("Fooled1", 1234); q:SetAttribute("Fooled2", nil); t.equal(signs(), { PedestalSlot_1 = "FOOLED\n1,234 PEOPLE!" })
		q:SetAttribute("Fooled1", nil); q:SetAttribute("Fooled4", nil); t.equal(signs(), {})
	end)
	t.test("the name plates of the Mythics say COMING SOON until the thing is in the game", function()
		local plate = Instance.new("Part", workspace.GameTest)
		local label, item = Instance.new("TextLabel", Instance.new("SurfaceGui", plate)), Catalog.items.henryslostcrown
		local was = item.launch
		plate:SetAttribute("Item", item.id)
		for is, text in { [false] = "COMING SOON", [true] = "HENRY'S LOST CROWN" } do item.launch = is; mythics({ plate }); t.equal(label.Text, text) end
		item.launch = was
		label.Text = "?"
		for _, id in { "nonsense", false } do plate:SetAttribute("Item", id or nil); mythics({ plate }); t.equal(label.Text, "?") end
		local plates = game:GetService("CollectionService"):GetTagged("MythicName") -- the six show windows of the map, only read
		t.equal(#plates, 6, "rebuild the piece Stage")
		for _, x in plates do t.ok(Catalog.items[x:GetAttribute("Item")], x:GetFullName() .. " has a name that nobody knows") end
	end)

	---------------------------------------------------------------- the buttons that float over the things
	local floats = workspace.GamePrompts
	local function on(name) -- how many of them are switched on, and where the first one is
		local n, at = 0, nil
		for _, x in floats:GetChildren() do if x.Name == name and x.ProximityPrompt.Enabled then n += 1; at = at or x.Position end end
		return n, at
	end
	local all = { shelf = 1, tools = 1, snacks = 1, tonight = 1, extras = 1, book = 1, travel = 1, daily = 2 } -- always there
	t.test("every button has found its place on the map", function()
		d.soon(function() for name, n in all do if on(name) ~= n then return false end end return true end, "all of them", 4)
		for _, x in floats:GetChildren() do if x.Name ~= "upgrade" then t.ok(x.Position.Magnitude > 1, x.Name .. " has no place on the map") end end
		local near = {}
		for name in all do local _, at = on(name); for other, q in near do t.ok((q - at).Magnitude > 6, name .. " and " .. other .. " cover each other") end near[name] = at end
	end)
	t.test("SERVE! only when somebody stands at his counter, and not during a talk", function()
		t.equal(on("serve"), 0)
		for _ = 1, 60 do d.run(1); if Folk.waiting(State.me.plot) then break end end
		d.soon(function() return on("serve") == 1 end, "SERVE!")
		local spot = workspace.Map.Shops["Shop " .. State.me.plot]:FindFirstChild("InspectSpot", true)
		local _, at = on("serve"); t.near((at - spot.Position).Magnitude, 1.6, 0.1, "over his own counter")
		t.ok(State.ask("serve"))
		d.soon(function() return on("serve") == 0 end, "he is talking")
		State.ask("deal", { act = "no" }); State.ask("deal", { act = "over" }); m.Desk.close(me)
	end)
	t.test("LOOK stands over everything on the stalls that is not sold", function()
		local free = 0
		for _, s in game:GetService("ReplicatedStorage").Live.Stalls:GetChildren() do for _, x in s:GetChildren() do if x:GetAttribute("Id") and not x:GetAttribute("Sold") then free += 1 end end end
		t.ok(free > 0); d.soon(function() return on("stall") == free end, "all " .. free)
		local one = game:GetService("ReplicatedStorage").Live.Stalls.Toys:FindFirstChildWhichIsA("Folder")
		one:SetAttribute("Sold", true)
		d.soon(function() return on("stall") == free - 1 end, "one is sold")
	end)
	t.test("TAKE PART only while there is an auction", function()
		State.set("phase", "Auction"); State.lot = { stage = "bid", n = 2, of = 8, ends = d.now + 9 }
		d.soon(function() return on("stand") == 8 end, "eight stands")
		State.lot = { stage = "bid", n = 8, of = 8, ends = d.now + 9 }
		d.soon(function() return on("stand") == 0 end, "too late for the last one")
		State.lot = nil; State.set("phase", "Shop")
	end)
	t.test("during his first day there is only the button he needs", function()
		Prompts.only({ "serve" }); task.wait(0.8)
		for _, x in floats:GetChildren() do if x.Name ~= "serve" then t.no(x.ProximityPrompt.Enabled, x.Name) end end
		Prompts.only(nil)
		d.soon(function() return on("book") == 1 end, "all of them again")
	end)
	floats:Destroy()
end
