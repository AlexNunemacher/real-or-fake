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
	local World = require(Client.World)
	local data = m.Profiles.learned(m.Profiles.get(me)); me:SetAttribute("Learning", nil) -- he has finished his first day
	data.extra.nights = 3 -- and he has seen some auctions
	local GOOD = { first = data.first, extra = { nights = 3 } }
	m.Profiles.tell(me, GOOD)
	d.sound = nil
	Hud.start()
	local noise = d.sound
	Toasts.start(); Prompts.start()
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
		State.set("phase", "Shop"); workspace:SetAttribute("Waits", true)
		d.soon(function() return label[1].Text == "AUCTION" and label[2].Text == "SOON!" end, "only beginners are here: a time that does not move would look broken")
		workspace:SetAttribute("Waits", nil)
		d.soon(function() return label[1].Text == "AUCTION IN" end, "it goes on")
		State.set("phase", "Auction")
		State.lot = { stage = "wait", ends = d.now + 30, n = 1, of = 8 }
		d.soon(function() return label[1].Text == "TAKE PART!" and label[2].Text == "0:30" end, "nobody is there yet")
		State.lot = { stage = "bid", ends = d.now + 9, n = 3, of = 8 }
		d.soon(function() return label[1].Text == "AUCTION" and label[2].Text == "3 / 8" end, "the third thing")
		State.lot = nil
		State.set("phase", "Shop")
	end)
	t.test("every goal leads to the place where he can do it, and the auction is purple", function()
		for _, q in { { "stock", "Stock" }, { "upgrade", "Upgrade" }, { "book", "Book" }, { "tonight", "Tonight" }, { "daily", nil, { to = "daily" } }, { "tools", nil, { to = "tools" } }, { "shop", nil, { to = "shop" } } } do
			d.quiet()
			send("me", { goal = { text = "Do it: " .. q[1], icon = "star", go = q[1], have = 3, need = 4 } })
			task.wait(0.15)
			t.equal(words(p.goal.gui), "Do it: " .. q[1]); t.ok(p.goal.color == Ui.color(q[1] == "tonight" and "royal" or "cream"), q[1])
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
			t.ok(table.find({ "shop", "stock", "daily", "tools", "upgrade", "book", "tonight", "stand" }, goal.go), "nobody knows this way: " .. tostring(goal.go))
		end
		data.first.guests = 1; look(); t.equal(m.Progress.goal(me).go, "shop"); data.first.guests = 2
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
	t.test("the red number counts what lies in the back room, but not his trophies", function()
		local dot = p.stock.gui:FindFirstChild("Dot")
		t.no(dot.Visible)
		gets("winklo"); gets("boltbot"); task.wait()
		t.ok(dot.Visible); t.equal(words(dot), "2")
		local one = State.items[next(State.items)]
		one.trophy = true; State.set("items", State.items); t.equal(words(dot), "1")
		for _, v in State.items do v.trophy = true end; State.set("items", State.items); t.no(dot.Visible, "nothing to do with them")
		for _, v in State.items do v.trophy = nil end; State.set("items", State.items); t.equal(words(dot), "2")
	end)
	t.test("the words on the buttons at the edge do not have to shrink", function()
		local Text = game:GetService("TextService")
		for _, name in { "stock", "book", "extras", "auction", "shop" } do
			local word = p[name].gui:FindFirstChild("Small", true)
			local ask = Instance.new("GetTextBoundsParams")
			ask.Text, ask.Size, ask.Font, ask.Width = word.Text, 21, word.FontFace, 1000
			local wide = Text:GetTextBoundsAsync(ask).X
			t.ok(wide <= p[name].gui.Size.X.Offset - 8, word.Text .. " needs " .. wide)
		end
		t.ok(p.gear.gui.Size.X.Offset >= 66 and p.gear.gui.Size.Y.Offset >= 66, "big enough for a finger")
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
	local function there() -- what he sees: first the bar at the top
		local out = {}
		for _, name in { "coins", "stars", "clock", "stock", "book", "extras", "auction", "shop", "gear", "goal" } do
			local x = p[name]
			if (typeof(x) == "Instance" and x or x.gui).Visible then table.insert(out, name) end
		end
		return table.concat(out, " ")
	end
	local ALL, GOAL = "coins stars clock stock book extras auction gear", { text = "Serve your customers!", icon = "hand", go = "shop" }
	local function beginner(more) -- his lesson runs, then it is over
		me:SetAttribute("Learning", true); send("me", { first = { guests = 0 }, extra = { nights = 0 }, goal = GOAL }); task.wait()
		t.equal(there(), "coins", "the lesson"); d.sound = nil
		me:SetAttribute("Learning", nil); send("me", more or {}); task.wait()
	end
	t.test("somebody who knows the game has everything at once, without a sound", function()
		t.equal(noise, nil); t.equal(there(), ALL)
		send("me", { first = false, extra = false }); task.wait(); t.equal(there(), ALL, "nobody has told us anything about him")
	end)
	t.test("a beginner gets the buttons one after the other", function()
		beginner(); t.equal(there(), "coins stars clock stock gear goal"); t.equal(d.sound, "pop"); d.sound = nil
		send("me", { first = { guests = 1 } }); task.wait(); t.equal(there(), "coins stars clock stock gear goal", "one guest is still missing"); t.equal(d.sound, nil)
		d.open("Settings"); d.sound = nil; send("me", { first = { guests = 2 } }); task.wait(0.6); t.equal(there(), "coins stars clock stock gear goal", "behind a window he would not see it"); t.equal(d.sound, nil)
		Screens.close(); task.wait(); t.equal(there(), "coins stars clock stock book auction gear goal"); t.equal(d.sound, "pop")
		d.sound = nil; send("me", { extra = { nights = 1 } }); task.wait(); t.equal(there(), ALL .. " goal"); t.equal(d.sound, "pop")
	end)
	t.test("the auction can be reached earlier than that: AUCTION comes at once, and it stays", function()
		beginner(); State.set("phase", "Bell"); task.wait(); t.equal(there(), "coins stars clock stock auction gear goal"); t.equal(d.sound, "pop")
		State.set("phase", "Results"); task.wait(); t.equal(there(), "coins stars clock stock auction gear goal"); State.set("phase", "Shop")
	end)
	t.test("between the lesson and the window YOUR SHOP IS OPEN there is no goal: nothing else to press before it", function()
		beginner({ first = { guests = 0, open = false } }); t.equal(there(), "coins stars clock stock gear")
		send("me", { first = { guests = 0, open = true } }); task.wait(); t.equal(there(), "coins stars clock stock gear goal")
	end)
	t.test("the lesson ends by itself: nobody has to send news", function()
		me:SetAttribute("Learning", true); d.soon(function() return there() == "coins" end, "it begins again")
		me:SetAttribute("Learning", nil); d.soon(function() return there() ~= "coins" end, "it is over")
	end)
	t.test("his first real auction: the goal and AUCTION lead straight to the stage, whatever the server says", function()
		beginner({ first = { guests = 2 } }); t.equal(words(p.goal.gui), GOAL.text)
		State.set("phase", "Bell"); task.wait(); t.equal(words(p.goal.gui), "Go to the auction!"); t.ok(p.goal.color == Ui.color("royal"))
		d.quiet(); d.press(p.goal); task.wait(0.05); t.equal(#d.wishes("stand"), 1); t.equal(Screens.now, nil, "he has something that he could send, but this time he only has to go")
		d.press(p.auction); task.wait(0.05); t.equal(#d.wishes("stand"), 2); t.equal(Screens.now, nil)
		t.no(Hud.waits(), "the server has said no twice, here it is still day"); t.ok(p.goal.gui.Visible)
		local ask, day = State.ask, State.day
		function State.ask(name, q) if name == "stand" then return true end return ask(name, q) end
		d.press(p.goal); task.wait(0.05); t.ok(Hud.waits(), "now he has his place, and the bell still rings"); t.no(p.goal.gui.Visible, "no goal sends him there again, and none sends him away"); State.ask = ask
		State.day = day + 1; d.soon(function() return p.goal.gui.Visible end, "the next evening he has none yet"); State.day = day; d.soon(function() return not p.goal.gui.Visible end)
		State.set("phase", "Auction"); task.wait(); t.no(p.goal.gui.Visible, "the bell is over, in a moment it begins for him: nothing else comes up in between"); State.set("phase", "Bell")
		State.set("lotMe", { run = "big" }); task.wait(); t.equal(words(p.goal.gui), GOAL.text, "he takes part"); State.set("lotMe", nil); task.wait(); t.equal(words(p.goal.gui), "Go to the auction!", "he has left in the middle")
		State.set("phase", "Auction"); State.set("lot", { stage = "bid", n = 8, of = 8, ends = d.now + 9 }); task.wait(); t.equal(words(p.goal.gui), GOAL.text, "too late"); State.set("lot", nil)
		State.set("phase", "Bell"); send("me", { extra = { nights = 1 } }); task.wait(); t.equal(words(p.goal.gui), GOAL.text, "he has seen one"); State.set("phase", "Shop")
	end)
	t.test("MY SHOP only when he is far away from it", function()
		local where, home = Hud.where, Hud.home(State.me.plot)
		t.ok(home, "his shop is there")
		function Hud.where() return home + Vector3.new(0, 0, 70) end
		t.ok(Hud.far()); d.soon(function() return p.shop.gui.Visible end, "far away"); d.quiet(); d.press(p.shop); task.wait(); t.equal(d.wishes("go"), { { to = "shop" } })
		function Hud.where() return home + Vector3.new(0, 0, 50) end
		t.no(Hud.far()); d.soon(function() return not p.shop.gui.Visible end, "near it")
		Hud.where = where
	end)
	t.test("the first picture waits until his own shop can be seen, but never for long", function()
		t.ok(World.home(8), "it is there")
		local plot, from = State.me.plot, os.clock()
		State.me.plot = 99 -- there is no such shop here
		t.no(World.home(0.4)); t.near(os.clock() - from, 0.5, 0.4)
		State.me.plot = plot
	end)
	t.test("a weak phone keeps only what is near: his shop is not there, and that is far away too", function()
		beginner({ first = { guests = 2 } }); State.set("phase", "Shop"); send("me", { goal = GOAL }); task.wait()
		local plot, waiting, where, home = State.me.plot, Folk.waiting, Hud.where, Hud.home(State.me.plot)
		function Hud.where() return home + Vector3.new(0, 0, 200) end
		State.me.plot = 99 -- there is no such shop here
		function Folk.waiting() return {} end
		t.ok(Hud.far()); d.soon(function() return p.shop.gui.Visible end, "MY SHOP is there")
		d.quiet(); d.press(p.goal); task.wait(0.05); t.equal(d.wishes("go"), { { to = "shop" } }, "the goal brings him home"); t.equal(d.wishes("serve"), {})
		State.me.plot, Folk.waiting, Hud.where = plot, waiting, where
	end)
	send("me", { first = GOOD.first, extra = GOOD.extra, goal = false }); task.wait()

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
		send("me", { safe = false }); send("me", { safe = false })
		d.soon(function() return #toasts() == 1 end, "the first message")
		task.wait(1.5); t.equal(#toasts(), 1, "only once")
		send("me", { safe = true })
		d.soon(function() return #toasts() == 2 end, "the second message")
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
	t.test("FOOLED 7 BIDDERS! floats over the fake on a show stand, and goes away with it", function()
		local live = game:GetService("ReplicatedStorage").Live
		local q = live.Shops[tostring(State.me.plot)]
		local function signs() -- { [name of the place] = the words over it }
			World.fooled(live)
			local out = {}
			for _, x in Ui.home:GetChildren() do if x.Name == "Fooled" then t.no(out[x.Adornee.Name], "two signs over one stand"); out[x.Adornee.Name] = words(x); t.no(x.AlwaysOnTop) end end
			return out
		end
		t.equal(signs(), {})
		q:SetAttribute("Fooled1", 7); q:SetAttribute("Fooled2", 1); q:SetAttribute("Fooled4", 3) -- a Corner Shop has only two stands
		for _ = 1, 2 do t.equal(signs(), { PedestalSlot_1 = "FOOLED\n7 BIDDERS!", PedestalSlot_2 = "FOOLED\n1 BIDDER!" }) end
		q:SetAttribute("Fooled1", 1234); q:SetAttribute("Fooled2", nil); t.equal(signs(), { PedestalSlot_1 = "FOOLED\n1,234 BIDDERS!" })
		q:SetAttribute("Fooled1", nil); q:SetAttribute("Fooled4", nil); t.equal(signs(), {})
	end)
	t.test("golden eyes: so many cards of the Fake of the Day were full. They stand beside the name and cover neither it nor the letters of the roof", function()
		local live, mine = game:GetService("ReplicatedStorage").Live, State.me.plot
		local q, other = live.Shops[tostring(mine)], live.Shops[tostring(mine % Config.PLOTS + 1)]
		local function signs() -- what is written on them
			World.eyes(live)
			local out = {}
			for _, x in Ui.home:GetChildren() do
				if x.Name ~= "Eyes" then continue end
				local name, at = x.Adornee, x.StudsOffsetWorldSpace -- it counts along the edges of the name plate. People see its front, that is -Z: their right side is -X
				t.equal({ name.Name, x.AlwaysOnTop }, { "OwnerName", false })
				t.ok(at.X < -name.Size.X / 2 and x.SizeOffset.X == 0.5, "it begins where the name ends"); t.ok(math.abs(at.Y) < 0.1 and at.Z < 0, "as high as the name, before the wall")
				t.ok(x.Size.X.Scale > 3 and x.Size.X.Offset < 20, "a thing of the world: the farther away, the smaller")
				table.insert(out, words(x))
			end
			table.sort(out)
			return out
		end
		local was = { q:GetAttribute("Cards"), other:GetAttribute("Cards") }
		q:SetAttribute("Cards", 0); other:SetAttribute("Cards", nil); t.equal(signs(), {})
		q:SetAttribute("Cards", 1); other:SetAttribute("Cards", 12)
		for _ = 1, 2 do t.equal(signs(), { "1", "12" }, "mine too") end
		q:SetAttribute("Cards", 2); other:SetAttribute("Cards", 0); t.equal(signs(), { "2" }, "he has gone home")
		q:SetAttribute("Cards", nil); t.equal(signs(), {})
		q:SetAttribute("Cards", was[1]); other:SetAttribute("Cards", was[2])
	end)
	t.test("the sign at the tent never shows a number that nobody has counted", function()
		local sign, real = Instance.new("Folder", workspace.GameTest), 0
		local function plate(name)
			local x = Instance.new("Part", sign)
			x.Name = name
			return Instance.new("TextLabel", Instance.new("SurfaceGui", x))
		end
		Instance.new("Part", sign) -- wood
		local big, small = plate("FooledText"), plate("Text")
		for _, q in { { false, "?", "" }, { { n = 0, wrong = 0 }, "?", "BE THE FIRST!" }, { { n = 5, wrong = 3 }, "3 OF 5", "WERE FOOLED" }, { { n = 1240, wrong = 769 }, "62%", "OF 1,240 PLAYERS\nWERE FOOLED" } } do
			World.score(sign, q[1])
			t.equal({ big.Text, small.Text }, { q[2], q[3] })
		end
		World.score(nil, false) -- it has not been streamed in yet
		for _, x in workspace.Map.FakeOfDay["Fake of the Day"].Score:GetChildren() do if x:FindFirstChildWhichIsA("SurfaceGui") then real += 1 end end
		t.equal(real, 2, "the map has the same two plates")
	end)
	t.test("the name plates of the Mythics say COMING SOON until the thing is in the game", function()
		local plate = Instance.new("Part", workspace.GameTest)
		local label, item = Instance.new("TextLabel", Instance.new("SurfaceGui", plate)), Catalog.items.henryslostcrown
		local was = item.launch
		plate:SetAttribute("Item", item.id)
		for is, text in { [false] = "COMING SOON", [true] = "HENRY'S LOST CROWN" } do item.launch = is; World.mythics({ plate }); t.equal(label.Text, text) end
		item.launch = was
		label.Text = "?"
		for _, id in { "nonsense", false } do plate:SetAttribute("Item", id or nil); World.mythics({ plate }); t.equal(label.Text, "?") end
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
		-- his goal "Serve your customers!" does the same, when he is near enough for the server. From further away it brings him home first
		local where = Hud.where
		send("me", { goal = { text = "Serve your customers!", icon = "hand", go = "shop" } }); task.wait(); d.quiet()
		function Hud.where() return spot.Position + Vector3.new(0, 0, Config.CUSTOMERS.near + 1) end
		d.press(p.goal); task.wait(0.15); t.equal({ #d.wishes("serve"), d.wishes("go")[1] }, { 0, { to = "shop" } })
		function Hud.where() return spot.Position + Vector3.new(0, 0, Config.CUSTOMERS.near - 1) end
		d.press(p.goal); d.soon(function() return State.deal and true end, "the talk begins"); t.equal({ #d.wishes("serve"), #d.wishes("go") }, { 1, 1 })
		Hud.where = where; send("me", { goal = false })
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
		local waits = Hud.waits
		function Hud.waits() return true end
		d.soon(function() return on("stand") == 0 end, "he has his place already")
		Hud.waits = waits
		d.soon(function() return on("stand") == 8 end, "he has left it")
		State.lot = { stage = "bid", n = 8, of = 8, ends = d.now + 9 }
		d.soon(function() return on("stand") == 0 end, "too late for the last one")
		State.lot = nil; State.set("phase", "Shop")
	end)
	t.test("during the lesson there is only the button he needs, in the small auction none", function()
		for _, list in { { "serve" }, {} } do
			Prompts.only(list); task.wait(0.8)
			for _, x in floats:GetChildren() do if x.Name ~= list[1] then t.no(x.ProximityPrompt.Enabled, x.Name) end end
		end
		Prompts.only(nil)
		d.soon(function() return on("book") == 1 end, "all of them again")
	end)
	floats:Destroy()
end
