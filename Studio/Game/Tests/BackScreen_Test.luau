-- WELCOME BACK: it comes by itself when nothing else is on the screen, shows everything once, every button does what it says, and nothing is left when it closes.
-- What Shops and Auction answer is played by a few lines here, as the contract says. The message itself comes by hand: what the server puts into it, Shoppers_Test looks at.
-- At the end this window and the others of the next day (the winners, the settings, tonight's auction, the Fake of the Day) hang on three kinds of screens. What they do: DailyScreens_Test, ItemScreens_Test
local Server = game:GetService("ServerScriptService").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Game = game:GetService("ReplicatedStorage").Game
local Device, Walls = require(script.Parent.Device), require(script.Parent.Walls)
local EARLY = 0.65 -- so long the window does not listen when it is new
local LONG = 28000 -- no price on a shelf can be longer

return function(t)
	local Config, Catalog, Net = require(Game.Config), require(Game.Catalog), require(Game.Net)
	local Forge, Profiles, Stock = require(Server.Forge), require(Server.Profiles), require(Server.Stock)
	local dice, stand = Random.new(3), nil -- stand = fn() -> what the auction answers
	Net.handle("stand", {}, function() return stand() end)
	Net.handle("go", { to = "word" }, function() return true end)
	Net.handle("daily", {}, function() return true, { key = "k1" } end)
	local d = Device.new(t, { screens = { "Back", "Stock", "Results", "Settings", "Tonight", "Daily" }, start = { Stock } })
	local me, Ui, State, Screens, press, soon, wishes = d.me, d.Ui, d.State, d.Screens, d.press, d.soon, d.wishes
	local Back, Line, far = Screens.get("Back"), require(Client.Line), false
	require(Client.Hud).far = function() return far end -- is he far away from his shop?
	local parts, walls = Back.parts, Walls.new(d)
	local heard = {}
	function Ui.sound(name) table.insert(heard, name) end
	Line.start()
	Back.start()
	Screens.get("Daily").drawer = d.drawer -- the thing of the day lies there already, and all of it has arrived
	require(Client.Inspector).ready = function() return true end
	Ui.make("Model", d.drawer, { Name = "k1" })

	local function reads(text) return d.reads("Back", text) end
	local function word() return parts.main.label.Text end
	local function cross() return d.buttons[Screens.cross()] end
	local function things() return Ui.home.BackScreen.Root.Panel.Body.Top.Sold.Things end
	local function count(what) -- so many of them hang in this window
		local n = 0
		for _, x in Ui.home.BackScreen.Root:GetDescendants() do if x.Name == what or x.ClassName == what then n += 1 end end
		return n
	end
	local function sold(n, more) -- so many things were sold, the first one is the cheapest
		local v = { hours = 9, coins = 0, sold = {}, back = {}, empty = n }
		for i = 1, n do
			v.sold[i] = { id = Catalog.launch[(i - 1) % #Catalog.launch + 1], price = 50 + i }
			v.coins += 50 + i
		end
		for k, x in more or {} do v[k] = x end
		return v
	end
	local function clean(level) -- an empty shop, no window, a quiet market day
		Screens.close()
		for uid in table.clone(Stock.items(me)) do Stock.remove(me, uid) end
		Profiles.get(me).shop = level or 1
		Profiles.tell(me, { shop = level or 1 })
		State.set("lot", false); State.set("lotMe", false); State.set("phase", "Shop")
		stand = function() return true end
		d.slow = false
		d.quiet(); table.clear(heard)
	end
	local function give(at, more) -- a thing in his shop
		local item = Forge.make(dice, { id = "boltbot", fake = false, wear = false })
		for k, v in more or {} do item[k] = v end
		Stock.add(me, item)
		if at then assert(Stock.move(me, item.uid, at)) end
		return item
	end
	local function done(n, back) soon(function() return count("Thing") + count("More") == n and (not back or Ui.seen(Ui.home.BackScreen.Root.Panel.Body.Top.Fakes.Stamp)) end, n .. " things") end

	t.test("it waits until no other window is open, and only the newest one comes", function()
		clean(); State.due = true
		Screens.open("Stock")
		Net.send(me, "away", sold(1)); task.wait(0.05); State.due = true; Net.send(me, "away", sold(2))
		task.wait(0.3); t.equal(Screens.now, "Stock")
		Screens.close()
		soon(function() return Screens.now == "Back" end, "now"); task.wait(0.05); t.equal(State.due, nil, "now the hand may point at the auction")
		done(2)
		Screens.close()
		task.wait(1.6); t.equal(Screens.now, nil, "the older one has nothing new to say")
		State.set("lot", { run = "big", n = 1, of = 5, stage = "bid" }); State.set("lotMe", { run = "big", n = 1 })
		Net.send(me, "away", sold(1))
		task.wait(0.5); t.equal(Screens.now, nil, "he stands at the auction")
		State.set("lotMe", false)
		soon(function() return Screens.now == "Back" end, "he has gone home")
	end)
	t.test("he has got his place at the auction: it waits until the show is over, his first item would tear it away", function()
		clean()
		State.set("day", 5); State.set("phase", "Bell"); t.ok(require(Client.Hud).stand())
		State.due = true; Net.send(me, "away", sold(1))
		task.wait(1.6); t.equal(Screens.now, nil, "the bell still rings, he waits at his stand")
		State.set("phase", "Auction"); State.set("lot", { run = "big", n = 1, of = 5, stage = "bid" }); State.set("lotMe", { run = "big", n = 1 })
		task.wait(0.5); t.equal(Screens.now, nil)
		State.set("lot", false); State.set("lotMe", false); State.set("day", 6); State.set("phase", "Shop")
		soon(function() return Screens.now == "Back" and State.due == nil end, "it is over, and the hand may point at AUCTION again")
	end)
	t.test("a tap that was meant for something else closes nothing", function()
		clean()
		Screens.open("Back", sold(1))
		press(parts.main); press(cross()); t.equal(Screens.now, "Back")
		task.wait(EARLY); press(parts.main); t.equal(Screens.now, nil)
		Screens.open("Back", sold(1)); task.wait(EARLY); press(cross()); t.equal(Screens.now, nil, "the cross")
	end)
	t.test("what was sold: one after the other, never more than two new pictures in one frame, all of it within 1.5 seconds", function()
		clean(4)
		for _, n in { 1, 5, 9, 10, 30 } do
			local all, before, most, from = math.min(n, Config.AWAY.show), d.pictures, 0, os.clock()
			local v = sold(n)
			Screens.open("Back", v)
			t.equal(d.pictures, before, "the window itself comes first")
			local last, frames = before, 0
			while d.pictures < before + all and frames < 600 do
				task.wait()
				frames += 1
				most = math.max(most, d.pictures - last)
				last = d.pictures
			end
			t.ok(most <= 2, "so many pictures in one frame: " .. most)
			t.ok(os.clock() - from < 1.5 or frames < 30, "it takes too long: " .. os.clock() - from) -- frames: Studio has stood still
			done(all + (n > all and 1 or 0))
			soon(function() return reads(d.State and "$" .. (v.coins >= 1000 and string.format("%d,%03d", v.coins // 1000, v.coins % 1000) or v.coins)) end, "the sum of all " .. n)
			t.equal(reads("+"), n > all); t.equal(reads("+" .. n - all .. "\nmore"), n > all, "the rest is a number")
			t.ok(reads("$" .. 50 + n), "the dearest one is there"); t.equal(reads("$" .. 51), n <= all, "the cheapest one only when there is room")
			t.equal(d.pictures - before, all, "nothing is drawn twice")
			t.ok(reads("SOLD WHILE YOU WERE AWAY")); soon(function() return table.find(heard, "coins") ~= nil end, "the sum is complete, that can be heard")
			Screens.close("Back")
			t.equal(count("ViewportFrame"), 0, "no picture is left")
			table.clear(heard)
		end
	end)
	t.test("what is new in his Guidebook carries a sign, and it is never hidden behind the number", function()
		clean()
		local v = sold(12)
		v.sold[1].new, v.sold[4].new = true, true
		Screens.open("Back", v); done(Config.AWAY.show + 1)
		t.equal(count("New"), 2); t.ok(reads("NEW")); t.ok(reads("$51")); t.ok(reads("$54"))
		t.no(reads("$52"), "this one has to go")
		Screens.open("Back", sold(3)); done(3); t.equal(count("New"), 0)
	end)
	t.test("he closes it in the middle: nothing comes afterwards", function()
		clean()
		local n = d.pictures
		Screens.open("Back", sold(9, { back = { "winklo" } }))
		soon(function() return d.pictures > n end)
		Screens.close()
		local now = d.pictures
		task.wait(0.5)
		t.equal(d.pictures, now); t.equal(count("Thing"), 0); t.no(table.find(heard, "stamp"))
	end)
	t.test("a fake that came back: a word and the stamp, and nobody is blamed", function()
		clean()
		Screens.open("Back", sold(2, { back = { "winklo" } })); done(2, true)
		t.ok(reads("1 fake\ncame back!")); t.ok(reads("FAKE")); t.ok(reads("SOLD WHILE")); t.equal(word(), "NICE!")
		Screens.open("Back", sold(0, { back = { "winklo", "boltbot", "boltbot" } })); done(0, true)
		t.ok(reads("3 fakes\ncame back!")); t.no(reads("SOLD WHILE")); t.no(reads("Nobody bought")); t.no(reads("Empty shelf")); t.equal(word(), "OK", "there is nothing nice in it")
		t.no(table.find(heard, "bad"))
		for _, x in { "star", "sorry", "lost", "paid" } do t.no(string.find(string.lower(d.words("Back")), x), x) end
	end)
	t.test("nothing was sold: what he can do about it", function()
		clean()
		Screens.open("Back", { hours = 5, coins = 0, sold = {}, back = {}, empty = Config.SHOP[1].slots })
		t.ok(reads("Empty shelf!\nThings there sell while you sleep.")); t.no(reads("SOLD WHILE")); t.no(reads("came back")); t.equal(word(), "OK"); t.no(table.find(heard, "coins"))
		give(2)
		Screens.open("Back", { hours = 5, coins = 0, sold = {}, back = {}, empty = Config.SHOP[1].slots - 1 })
		t.ok(reads("Nobody bought today.\nTry lower prices!")); t.no(reads("Empty shelf"))
	end)
	t.test("a message with holes harms nobody", function()
		clean()
		Screens.open("Back"); t.ok(reads("Empty shelf!"), "it looks at the shelf itself")
		give(1)
		Screens.open("Back", {}); t.ok(reads("Nobody bought today."))
		Screens.open("Back", { sold = { { id = "nobodyknowsit" }, { id = "boltbot", price = 70 } } }); done(2); t.ok(reads("$70"))
		t.equal(Screens.now, "Back")
	end)
	t.test("the big button: an empty place and something to sell, or nothing to do", function()
		clean()
		Screens.open("Back", sold(4)); t.equal(word(), "NICE!", "he has nothing to put there"); t.no(Ui.seen(parts.shop.gui))
		local item = give(nil, { sticker = "FAKE" })
		t.equal(word(), "NICE!", "he thinks himself that it is a fake")
		item.sticker = nil; Stock.touch(me, item)
		t.equal(word(), "FILL MY SHELF", "it looks again")
		task.wait(EARLY); press(parts.main); t.equal(Screens.now, "Stock")
		for i = 1, 4 do give(i) end
		Screens.close(); Screens.open("Back", sold(4)); t.equal(word(), "NICE!", "no place is free")
		t.equal(#wishes("stand"), 0)
	end)
	t.test("the bell rings while he reads: now the stage is more important, and his finger is not fooled", function()
		clean()
		give()
		Screens.open("Back", sold(1)); task.wait(EARLY)
		State.set("phase", "Bell")
		t.equal(word(), "GO TO THE AUCTION!"); t.ok(Ui.seen(parts.shop.gui))
		press(parts.main); t.equal(#wishes("stand"), 0, "he wanted to press FILL MY SHELF")
		task.wait(EARLY)
		stand = function() return false, "Too late for tonight!" end
		press(parts.main); t.ok(d.said("Too late for tonight!")); t.equal(Screens.now, "Back")
		stand = function() return true end
		d.slow = true
		press(parts.main); t.no(parts.main.on, "gray until the answer is there"); press(parts.main); t.equal(Screens.now, "Back")
		d.slow = false
		soon(function() return Screens.now == nil end, "there he goes")
		t.equal(#wishes("stand"), 2)
		Screens.open("Back", sold(1)); task.wait(EARLY)
		press(parts.shop); t.equal(Screens.now, nil); t.equal(wishes("go"), {}, "he stands there already")
		far = true; Screens.open("Back", sold(1)); task.wait(EARLY); press(parts.shop); t.equal(Screens.now, nil); t.equal(wishes("go"), { { to = "shop" } }); far = false
		Screens.open("Back", sold(1)); State.set("phase", "Results"); t.equal(word(), "FILL MY SHELF", "too late for the stage"); t.no(Ui.seen(parts.shop.gui))
	end)
	t.test("he goes away while the answer is on its way: it closes no other window", function()
		clean()
		State.set("phase", "Bell")
		Screens.open("Back", sold(1)); task.wait(EARLY)
		d.slow = true
		press(parts.main); Screens.close(); Screens.open("Back", sold(2))
		d.slow = false
		task.wait(0.2)
		t.equal(Screens.now, "Back"); t.ok(parts.main.on)
	end)

	function Ui.show(x, is) x.Visible = is end -- from here on without the little jumps: only the finished window can be measured
	function Ui.pop() end
	for name, size in Walls.sizes do
		t.test("everything can be read and pressed on " .. name, function()
			local bad = {}
			walls.screen(size)
			clean(4)
			for _, q in { { 0, 1 }, { 1, 0 }, { 3, 12 }, { 4, 0 }, { 5, 1 }, { 9, 0 }, { 10, 0 }, { 30, 12, "Bell" } } do -- so many were sold, so many came back
				local n, back = q[1], q[2]
				local v = sold(n, { coins = LONG * n, back = table.create(back, "boltbot") })
				for _, x in v.sold do x.price, x.new = LONG, true end
				State.set("phase", q[3] or "Shop")
				Screens.open("Back", v); done(math.min(n, Config.AWAY.show + 1), back > 0)
				if n > 0 then soon(function() return reads("$" .. LONG * n // 1000 .. ",000") end) end
				task.wait(); task.wait()
				walls.tidy("Back", n .. " sold, " .. back .. " came back", bad)
				local all, room, boxes = {}, walls.area(things()), {} -- the things lie in their rows, and no sign covers a price
				for _, x in things():GetDescendants() do all[x.Name] = all[x.Name] or {}; table.insert(all[x.Name], x:IsA("GuiObject") and walls.area(x) or nil) end
				for _, a in all.Thing or {} do
					if not walls.inside(a, room, 1) then table.insert(bad, n .. " sold: one is outside") end
					for _, b in boxes do if walls.touch(a, b, 0.5) then table.insert(bad, n .. " sold: two in one place") end end
					table.insert(boxes, a)
				end
				for _, a in all.New or {} do for _, b in all.Price do if walls.touch(a, b, 1) then table.insert(bad, n .. " sold: NEW covers a price") end end end
				t.equal(#boxes, math.min(n, Config.AWAY.show)); t.equal(#(all.New or {}), #boxes)
			end
			for empty = 0, 16, 16 do
				Screens.open("Back", { sold = {}, back = {}, empty = empty }); task.wait(); task.wait()
				walls.tidy("Back", "nothing sold, " .. empty .. " empty", bad)
			end
			t.equal(bad, {})
		end)
		t.test("the other windows of the next day on " .. name, function()
			local bad = {}
			walls.screen(size)
			clean(1)
			local function look(window, note, o) task.wait(); task.wait(); walls.tidy(window, window .. ", " .. note, bad, o) end
			-- the winners. Under them his shelf and his next Eye Rank
			local Results, all = Screens.get("Results"), {}
			State.results = { eyes = { name = "Patrick_Grandmaster7", by = 7, n = 5 }, bluff = { name = "Ann", by = me.UserId, id = "patrickgrandmaster", n = 12 }, bargain = { name = "Cat", by = 8, id = "machinoman", price = 1234500, worth = 2345600 } }
			for i, q in { { 0, 0, 24, "for your shelf!", "SPOTTER: 1 to go" }, { 4, 0, 25, "4 of 4 are empty", "APPRAISER: 225 to go" }, { 0, 3, 800, "Good time for a break!", "MASTER: 1,200 to go" }, { 0, 4, 2000, "Full! It sells", "MASTER!" } } do -- so many things in the back room, on the shelf, Eye Points, the words
				clean(1)
				for _ = 1, q[1] do give() end
				for k = 1, q[2] do give(k) end
				Profiles.tell(me, { eye = q[3] })
				Results.nights = q[2] == 3 and 3 or 1
				Screens.open("Results")
				for _, part in { "eyes", "bluff", "bargain" } do Results.parts[part].Visible = true end
				t.ok(d.reads("Results", q[4]), q[4]); t.ok(d.reads("Results", q[5]), q[5])
				look("Results", q[4])
			end
			State.results = nil; Screens.open("Results"); look("Results", "no winners")
			-- the settings, everything as loud as it can be, and off
			for _, loud in { true, false } do
				local v = loud and Config.SETTINGS.most or 0
				Profiles.tell(me, { settings = { music = v, sound = v, voice = v, buzz = loud } })
				Screens.open("Settings"); look("Settings", loud and "loud" or "off")
			end
			-- tonight's auction with nothing to send, and for somebody whom Roblox does not let trade
			clean(1)
			for _, trades in { true, false } do
				Profiles.tell(me, { extra = { trades = trades } })
				for _, phase in { "Shop", "Bell" } do State.set("phase", phase); Screens.open("Tonight"); look("Tonight", phase .. (trades and ", nothing to send" or ", no trades")) end
			end
			Profiles.tell(me, { extra = {} }); State.set("phase", "Shop")
			-- the Fake of the Day. The sides around the thing are narrow: their letters and buttons are smaller there, as at the counter
			local day, side = State.now() // 86400, { letter = 16, finger = 42 }
			local function daily(v) v.day, v.id = day, "patrickgrandmaster"; for _, k in { "done", "fake", "right", "truth", "tier", "flaws" } do if v[k] == nil then v[k] = false end end; Net.send(me, "daily", v) end
			for _, fooled in { false, { n = 0, wrong = 0 }, { n = 19, wrong = 19 }, { n = 1234567, wrong = 1234567 } } do
				daily({ fooled = fooled, card = { marks = {}, full = 0 } })
				Screens.open("Daily"); look("Daily", "guess, " .. (fooled and fooled.n or "no number"), side)
			end
			task.wait(0.35); press(Screens.get("Daily").parts.real); look("Daily", "question", side); Screens.close()
			for n = 0, Config.DAILY.days do
				daily({ done = true, fake = true, right = true, truth = "fake", tier = "Good", flaws = {}, fooled = { n = 1234567, wrong = 1234567 }, card = { marks = table.create(n, true), full = 1 } })
				Screens.open("Daily"); task.wait(0.2); look("Daily", "card with " .. n, side)
				local card, places = Ui.home.DailyScreen.Root.Middle.Card, {}
				for i = 1, Config.DAILY.days do
					local a = walls.area(card.Row["Place" .. i])
					if not walls.inside(a, walls.area(card), 0) then table.insert(bad, "place " .. i .. " lies outside of the card") end
					if i > 1 and walls.touch(a, places[i - 1], 0.5) then table.insert(bad, "place " .. i .. " lies on the one before") end
					places[i] = a
				end
				Screens.close()
			end
			t.equal(bad, {})
		end)
	end
	t.test("no message told him more than he may know", function() t.equal(d.secret, nil) end)
	Screens.close()
end
