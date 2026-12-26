-- The Fake of the Day, tonight's winners and the settings against the real server modules: one guess is sent once, nothing can be read before it, the camera
-- is free again however the screen ends, no window pushes itself over something else. Everything has the size of a small phone, so tidy() can also measure if all words fit.
-- The other kinds of screens: BackScreen_Test. The winners have to wait for many things. To save time they wait while other tests run
local TextService = game:GetService("TextService")
local Server = game:GetService("ServerScriptService").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Game = game:GetService("ReplicatedStorage").Game
local Device = require(script.Parent.Device)
local LOCK = 0.32 -- a new page does not listen for so long
local PARTS = { "eyes", "bluff", "bargain" }
local ALL = { eyes = { name = "Ben", by = 1, n = 1 }, bluff = { name = "Ann", id = "boltbot", n = 3 }, bargain = { name = "Cat", by = 2, id = "grimjaw", price = 390, worth = 1000 } } -- Ann = me

return function(t)
	local Config, Net, Rules, Catalog = require(Game.Config), require(Game.Net), require(Game.Rules), require(Game.Catalog)
	local Store, Forge, Profiles, Stock = require(Server.Store), require(Server.Forge), require(Server.Profiles), require(Server.Stock)
	local Models, Progress, DailyServer = require(Server.Models), require(Server.Progress), require(Server.Daily)
	local Ui, State, Inspector, Line = require(Client.Ui), require(Client.State), require(Client.Inspector), require(Client.Line)
	local DAYS = Config.DAILY.days

	---------------------------------------------------------------- the server. It is always noon, only travel() goes on to another day
	local day, clock, d, keys = 20812, 1000, nil, 0
	Store.memory()
	Models.off = true
	Profiles.time = function() return day * 86400 + 43200 end
	function Models.give() keys += 1; Ui.make("Model", d.drawer, { Name = "k" .. keys }) return "k" .. keys end
	function Models.drop(_, key) local m = d.drawer:FindFirstChild(key); if m then m:Destroy() end end

	---------------------------------------------------------------- the device: a small phone. The bar of the Roblox buttons takes 58 off for a window
	Ui.scale, Ui.size, Ui.small, Ui.phone = 1, Vector2.new(960, 540), 1, true
	local layer = Ui.layer
	function Ui.layer(name, order, edge)
		local root, g = layer(name, order, edge)
		root.Size = UDim2.fromOffset(960, edge == "device" and 540 or 482)
		return root, g
	end
	local listeners, on = 0, State.on
	function State.on(...) listeners += 1; return on(...) end
	d = Device.new(t, { screens = { "Daily", "Results", "Settings", "Stock" }, start = { Stock, Progress, DailyServer } })
	local me, Screens, open, press, reads, said, soon, wishes = d.me, d.Screens, d.open, d.press, d.reads, d.said, d.soon, d.wishes
	local Daily, Results = Screens.get("Daily"), Screens.get("Results")
	Daily.drawer = d.drawer
	State.now = function() return Profiles.time() end
	local heard = {}
	function Ui.sound(name) table.insert(heard, name) end
	Screens.add({ name = "Fair", mode = true, build = function() end, open = function() end }) -- something important, for example the counter
	local ask, answers = Net.ask, {} -- answers.vote = fn(real): what the device hears instead of the answer of the server
	function Net.ask(name, data)
		local n, fn = #d.asked, answers[name]
		if not fn then return ask(name, data) end
		local ok, answer = fn(function() return ask(name, data) end)
		if #d.asked == n then table.insert(d.asked, { name, data or {} }) end
		return ok, answer
	end
	local looks, here = {}, true -- every look at a thing, as long as it is open it holds the camera. here = false: parts of the model are still on their way
	local stub = Inspector.open
	function Inspector.open(q)
		local look = stub(q)
		look.open, look.rings = true, {}
		function look.close() look.open = false end
		function look.spot() look.turned = true end
		function look.sign(_, key, point) look.rings[key] = point ~= nil or nil end
		table.insert(looks, look)
		return look
	end
	function Inspector.ready() return here end
	local function held() local n = 0; for _, q in looks do if q.open then n += 1 end end return n end -- so many looks hold the camera
	local shows, was = 0, Results.open
	function Results.open(...) shows += 1; return was(...) end
	Results.me = me
	ALL.bluff.by = me.UserId
	Results.start()

	local function fresh() Screens.close(); d.slow, here = false, true; table.clear(answers); table.clear(heard); d.quiet() end
	local function travel(fake) -- to the next day with a fake (true), a real one (false) or any thing. The device hears it like at midnight
		for _ = 1, 60 do
			day += 1
			if fake == nil or (Forge.daily(day).fake ~= nil) == fake then break end
		end
		clock += 1
		DailyServer.step(clock)
		t.equal(State.daily.day, day)
		return Forge.daily(day)
	end
	local function guessed() local q = Profiles.get(me).daily return q ~= nil and q.day == day end -- what the server knows
	local function people() -- does he read what the server says about how many were fooled? As long as nobody has counted there is nothing
		if not State.daily.fooled then return not reads("Daily", "were fooled") and not reads("Daily", "Be the first!") end
		local big, small = Rules.fooled(State.daily.fooled)
		return reads("Daily", big .. "\n" .. string.gsub(small, " were", "\nwere"))
	end
	local function marks() -- the stamps on his card as he sees them now: { true, false ... }, nil = there is no card on the screen
		local out, card = {}, Ui.home.DailyScreen.Root.Middle.Card
		if not Ui.seen(card) then return nil end
		for i = 1, DAYS do
			local place = card.Row["Place" .. i]
			local right, wrong = place:FindFirstChild("Right"), place:FindFirstChild("Wrong")
			t.no(right and wrong, "two stamps in one place")
			if right or wrong then out[#out + 1] = right ~= nil; t.equal(#out, i, "no place is left out") end
		end
		t.equal(card.Row["Place" .. DAYS]:FindFirstChild("Icon") ~= nil, #out < DAYS, "the present waits at the end")
		t.ok(reads("Daily", #out .. " OF " .. DAYS))
		return out
	end
	local function stamps(n) soon(function() local all = marks() return all ~= nil and #all == n end, "so many stamps lie on the card: " .. n) end
	local function choose(what) press(Daily.parts[what]); task.wait(LOCK) end -- the question is there now

	---------------------------------------------------------------- tidy: letters and buttons are big enough, nothing lies on something else
	local KIT = { Guide = true, Key = true, Tools = true, Test = true, Thumb = true } -- not made by these screens
	local function rect(x, by) local p, s = x.AbsolutePosition, x.AbsoluteSize; local a, b = s.X * (by or 0), s.Y * (by or 0) return { p.X + a, p.Y + b, p.X + s.X - a, p.Y + s.Y - b } end
	local function letters(x) -- where they really are inside of their label
		local p, s, b = x.AbsolutePosition, x.AbsoluteSize, x.TextBounds
		local side = x.TextXAlignment == Enum.TextXAlignment.Left and 0 or x.TextXAlignment == Enum.TextXAlignment.Right and 1 or 0.5
		local a, c = p.X + (s.X - b.X) * side, p.Y + (s.Y - b.Y) / 2
		return { a, c, a + b.X, c + b.Y }
	end
	local function inside(a, b, by) return a[1] >= b[1] - by and a[3] <= b[3] + by and a[2] >= b[2] - by and a[4] <= b[4] + by end
	local function fits(x) -- are its letters at least 21 high, and is there room for all of them? Waits some frames
		local size = x.TextScaled and 21 or x.TextSize
		local function measure(words, width)
			local q = Instance.new("GetTextBoundsParams")
			q.Text, q.Font, q.Size, q.Width = words, x.FontFace, size, width
			return TextService:GetTextBoundsAsync(q)
		end
		local ok, b = size >= 21, measure(x.ContentText, math.max(x.AbsoluteSize.X, 1))
		ok = ok and b.X <= x.AbsoluteSize.X + 1 and b.Y * x.LineHeight <= x.AbsoluteSize.Y + 1
		if x.TextScaled then -- such a label never breaks a word, it shrinks
			for word in string.gmatch(x.ContentText, "%S+") do ok = ok and measure(word, 1e4).X <= x.AbsoluteSize.X + 1 end
		end
		return ok
	end
	local chosen -- where a controller starts
	function Ui.choose(b) chosen = b end
	local function tidy(name, page)
		local root, things, small, busy, codes = Ui.home[name .. "Screen"].Root, {}, {}, 0, {}
		t.ok(chosen and Ui.seen(chosen.gui), page .. ": a controller starts on a button that he can see")
		local function kit(x) while x ~= root do if KIT[x.Name] then return true end; x = x.Parent end return false end
		for _, x in root:GetDescendants() do
			if not x:IsA("GuiObject") or not Ui.seen(x) or kit(x) then continue end
			local where, r = page .. ": " .. string.gsub(x:GetFullName(), "^.-Root%.", ""), nil
			if x:IsA("TextLabel") and x.Text ~= "" then
				r, where = letters(x), where .. " '" .. x.Text .. "'"
				busy += 1
				task.spawn(function() if not fits(x) then table.insert(small, where) end; busy -= 1 end)
				t.ok(inside(r, rect(x.Parent), 4), where .. " does not fit into its place")
			elseif d.buttons[x] then
				r = rect(x)
				t.ok(x.AbsoluteSize.Y >= 65.5, where .. " is too low for a finger")
				t.ok(inside(r, rect(root), 12), where .. " leaves the screen")
				for _, what in { "key", "pad" } do
					local code = d.buttons[x].o[what]
					if code then t.no(codes[code], where .. " has the same key as another button"); codes[code] = true end
					t.ok(code ~= Enum.KeyCode.ButtonA, where .. ": A belongs to the button that is selected, or two of them are pressed")
				end
			elseif x:IsA("ImageLabel") and x.Name == "Icon" then r = rect(x, 0.12) end -- the corners of a picture are empty
			if r then table.insert(things, { x, r, where }) end
		end
		for i, a in things do
			for k = i + 1, #things do
				local b = things[k]
				local p, q = a[2], b[2]
				local over = p[1] < q[3] - 2 and q[1] < p[3] - 2 and p[2] < q[4] - 2 and q[2] < p[4] - 2
				if over and not a[1]:IsDescendantOf(b[1]) and not b[1]:IsDescendantOf(a[1]) then t.ok(false, a[3] .. " lies on " .. b[3]) end
			end
		end
		soon(function() return busy == 0 end)
		t.equal(small, {}, "letters smaller than 21")
	end

	---------------------------------------------------------------- the Fake of the Day
	t.test("nobody can read the answer before the guess", function()
		local thing = travel(true)
		here = false
		Screens.open("Daily")
		local p = Daily.parts
		t.equal(held(), 0, "a rivet that is still on its way looks like a fake")
		t.no(p.real.on); t.no(p.fake.on)
		press(p.fake); t.ok(said("One moment")); t.no(Ui.seen(p.yes.gui))
		here = true
		soon(function() return held() == 1 end, "now all of it has arrived")
		t.ok(p.real.on); t.ok(p.fake.on)
		t.ok(reads("Daily", Catalog.items[thing.id].name)); t.ok(people()); t.ok(reads("Daily", "Every guess is a stamp!")); t.equal(marks(), nil, "the card comes at the end")
		for _, text in Forge.flaws(thing) do t.no(reads("Daily", text), text) end
		t.no(reads("Daily", "WRONG")); t.no(reads("Daily", "IS RIGHT")); t.equal(looks[#looks].rings, {})
		t.no(State.daily.truth or State.daily.tier or State.daily.flaws or State.daily.right); t.equal(d.secret, nil)
		task.wait(LOCK)
		tidy("Daily", "guess")
	end)
	t.test("a slip of the thumb costs nothing", function()
		local p = Daily.parts
		press(p.real); press(p.real); press(p.yes) -- at once: this finger wanted something else
		t.ok(reads("Daily", "You say")); t.ok(reads("Daily", "YES, REAL!")); t.no(reads("Daily", "Every guess"), "the question needs its place")
		task.wait(LOCK)
		tidy("Daily", "question")
		press(p.fake) -- he changes his mind
		t.ok(reads("Daily", "YES, FAKE!"))
		press(p.again)
		soon(function() return not Ui.seen(p.yes.gui) end, "he wants to look again")
		press(p.back)
		t.equal(Screens.now, nil); t.equal(held(), 0)
		t.equal(#wishes("vote"), 0); t.no(guessed())
	end)
	local function result(thing, what, before) -- the page that comes after the guess
		local truth = thing.fake and "fake" or "real"
		local right, rings = what == truth, {}
		soon(function() return reads("Daily", right and "YOU WERE RIGHT!" or "WRONG THIS TIME") end, "the result is there")
		if before then t.equal(Stock.coins(me) - before, right and Config.DAILY.right or Config.DAILY.wrong) end
		t.equal(reads("Daily", "+" .. Config.EYE.daily), right, "Eye Points only for being right")
		t.ok(people()); t.ok(reads("Daily", "12 h 0 min"), "the next one comes at midnight")
		local all = Profiles.get(me).card.marks
		stamps(#all); t.equal(marks(), all); t.equal(all[#all], right, "the last one is that of today")
		t.ok(reads("Daily", truth == "fake" and "FAKE! Red shows" or "It is REAL!"))
		for _, k in Config.SEEN do
			local text = Forge.flaws(thing)[k]
			if text then rings["ring_" .. k] = true; t.ok(reads("Daily", text), text) end
		end
		t.equal(looks[#looks].rings, rings, "rings only where something can be seen"); t.equal(held(), 1)
		t.no(Ui.seen(Daily.parts.real.gui)); t.no(Ui.seen(Daily.parts.yes.gui)); t.no(Ui.seen(Daily.parts.back.gui))
	end
	t.test("one guess, and what it brings", function()
		fresh()
		State.lotMe = {}; State.set("lot", { stage = "reveal" }); Net.send(me, "results", { day = 2 }); Net.send(me, "results", ALL) -- the winners have to wait, see below
		local thing = travel(true)
		Profiles.get(me).eye = 0 -- or a new rank brings coins too
		local before, p = Stock.coins(me), open("Daily")
		choose("fake")
		press(p.yes); press(p.yes); press(p.yes)
		result(thing, "fake", before)
		soon(function() return reads("Daily", "+" .. Rules.money(Config.DAILY.right)) end, "the coins")
		t.equal(wishes("vote"), { { fake = true } }); t.ok(guessed())
		t.ok(table.find(heard, "win"))
		Net.send(me, "daily", { fooled = { n = 45, wrong = 45 } }); t.ok(reads("Daily", "100%\nof 45 players\nwere fooled"), "the number goes on")
		tidy("Daily", "result")
		soon(function() return looks[#looks].turned end, "the stamp has gone, now he sees the first mistake")
		press(p.done)
		t.equal(Screens.now, nil); t.equal(held(), 0)
	end)
	t.test("the winners come when nothing else is on the screen, and stay until the next bell", function()
		task.wait(0.3)
		t.equal(shows, 0, "the stamp of the last item is still there")
		State.set("lot", { stage = "over" })
		soon(function() return Screens.now == "Results" end, "now")
		State.lotMe = nil
		t.equal(shows, 1); t.ok(string.find(Results.parts.eyes.Who.Text, "Ben"), "the newest message")
		for _, phase in { "Results", "Shop", "Shop" } do State.set("phase", phase); t.equal(Screens.now, "Results", "a new day begins, and he can still read: " .. phase) end
		press(Results.parts.done); t.equal(Screens.now, "Results", "it has come by itself: this tap was meant for something else")
		State.set("phase", "Bell"); t.equal(Screens.now, nil, "now the next auction is more important")
		State.set("phase", "Shop")
	end)
	t.test("who has guessed already sees the result at once, and it leaves nothing behind", function()
		fresh()
		local thing, n, many = Forge.daily(day), listeners, {}
		for i = 1, 3 do
			Screens.open("Daily")
			result(thing, "fake")
			t.ok(reads("Daily", "+" .. Rules.money(Config.DAILY.right))); t.ok(Ui.home.DailyScreen.Root:FindFirstChild("Stamp"), "the big stamp")
			Screens.close()
			t.equal(held(), 0)
			many[i] = #Ui.home.DailyScreen:GetDescendants()
		end
		t.equal(many[3], many[2], "opened again and again"); t.equal(listeners, n)
		t.equal(#wishes("vote"), 0)
		local score = Ui.home.DailyScreen.Root.Side.Guess.Score.Big
		local old = score.Text
		Net.send(me, "daily", { fooled = { n = 50, wrong = 22 } }); t.equal(score.Text, old, "draws only while it is open")
	end)
	t.test("how many were fooled: only what was counted. Nobody knows it yet: then nothing stands there", function()
		fresh()
		travel(true)
		open("Daily")
		for _, q in { { false }, { { n = 0, wrong = 0 }, "?\nBe the first!" }, { { n = 5, wrong = 3 }, "3 OF 5\nwere fooled" }, { { n = 1240, wrong = 769 }, "62%\nof 1,240 players\nwere fooled" } } do
			Net.send(me, "daily", { fooled = q[1] })
			t.equal(reads("Daily", "fooled") or reads("Daily", "Be the first!"), q[2] ~= nil)
			if q[2] then t.ok(reads("Daily", q[2]), q[2]) end
			tidy("Daily", "guess, " .. (q[2] or "no number"))
		end
		t.ok(reads("Daily", "Every guess is a stamp!")); State.daily.card = nil
		Net.send(me, "daily", { fooled = false }); t.no(reads("Daily", "Every guess"), "no word about a card that nobody knows")
	end)
	t.test("the card: golden when he was right, brown when not. Today's stamp falls last, the seventh brings a golden eye", function()
		local function card(n) -- every third guess was wrong
			local list = {}
			for i = 1, n do list[i] = i % 3 ~= 0 end
			return { marks = list, full = n == DAYS and 1 or 0 }
		end
		for _, n in { 1, 3, DAYS } do
			fresh()
			travel(true)
			local mine = card(n)
			answers.vote = function() return true, { right = mine.marks[n], truth = "fake", tier = "Good", flaws = {}, coins = 150, eye = 15, fooled = { n = 12345, wrong = 6789 }, card = mine } end
			open("Daily")
			choose("fake"); press(Daily.parts.yes)
			t.equal(marks(), nil, "first the big stamp")
			table.clear(heard)
			stamps(n - 1); t.equal(#d.big, 0)
			stamps(n); t.equal(marks(), mine.marks); t.ok(table.find(heard, "stamp"), "there it falls")
			t.ok(reads("Daily", "55%\nof 12,345 players\nwere fooled"))
			if n < DAYS then t.equal(#d.big, 0) else
				soon(function() return #d.big == 1 end, "seven", 3)
				t.equal({ d.big[1].title, d.big[1].text }, { "CARD FULL!", "A golden eye for your shop sign!\nAnd " .. Config.DAILY.throws .. " free throws!" })
			end
		end
		fresh()
		for n = 0, DAYS do -- he comes back: all of them lie there already
			Net.send(me, "daily", { done = true, fake = true, right = true, truth = "fake", tier = "Good", flaws = {}, card = card(n) })
			open("Daily"); t.equal(marks(), card(n).marks); tidy("Daily", "result, card with " .. n)
			Screens.close()
		end
		t.equal(#d.big, 0, "he has heard of it already")
	end)
	t.test("the seventh stamp, and he has left before the answer: he hears of it all the same, once", function()
		fresh()
		travel(true)
		d.quiet()
		local slow = true
		answers.vote = function()
			while slow do task.wait() end
			Net.send(me, "daily", { done = true, fake = true, right = true, truth = "fake", tier = "Good", flaws = {}, card = { marks = table.create(DAYS, true), full = 2 } })
			return true, { right = true, truth = "fake", tier = "Good", flaws = {}, coins = 150, eye = 15, fooled = false, card = { marks = table.create(DAYS, true), full = 2 } }
		end
		open("Daily"); choose("fake"); press(Daily.parts.yes); press(Daily.parts.back); t.equal(Screens.now, nil)
		slow = false
		soon(function() return #d.big == 1 end, "CARD FULL!", 5)
		Net.send(me, "daily", { fooled = false })
		open("Daily"); stamps(DAYS); t.no(reads("Daily", "fooled"), "nobody has counted yet"); tidy("Daily", "result, no number")
		task.wait(0.5); t.equal(#d.big, 1)
		Screens.close()
	end)
	t.test("a slow answer: he goes, comes back, presses everything. Still one guess", function()
		fresh()
		local thing = travel(false)
		local before, p = Stock.coins(me), open("Daily")
		choose("fake")
		local slow = true
		answers.vote = function(real) for _ = 1, 600 do if slow then task.wait() end end return real() end
		press(p.yes); press(p.yes); press(p.real)
		t.no(p.yes.on or p.real.on or p.fake.on, "gray until the answer is there"); t.no(Ui.seen(p.again.gui)); t.ok(reads("Daily", "Let me see"))
		press(p.back)
		t.equal(Screens.now, nil); t.equal(held(), 0)
		open("Daily")
		t.equal(held(), 1); t.no(p.real.on or p.fake.on, "still gray"); press(p.real); t.no(Ui.seen(p.yes.gui)); t.ok(reads("Daily", "Let me see"))
		press(p.back)
		here = false; Screens.open("Daily") -- and once more, now the thing comes later than the answer
		slow = false
		soon(function() return reads("Daily", "WRONG THIS TIME") end)
		here = true
		soon(function() return held() == 1 end, "the thing lies there again")
		result(thing, "fake", before)
		t.equal(wishes("vote"), { { fake = true } })
	end)
	t.test("every no of the server", function()
		fresh()
		local thing = travel(false)
		Profiles.get(me).eye = 0
		local before, p = Stock.coins(me), open("Daily")
		local function try(fn, words)
			answers.vote = fn
			choose("real")
			press(p.yes)
			if not words then return end
			soon(function() return said(words) and p.real.on and p.fake.on and not Ui.seen(p.yes.gui) end, words)
			task.wait(LOCK - 0.1)
		end
		try(function() return false, "loading" end, "not ready")
		try(function() return false, "offline" end, "No answer")
		Profiles.get(me).daily = { day = day, fake = true, right = false } -- another server knows more than this device
		try(nil, "guessed already")
		Profiles.get(me).daily = nil
		try(function(real) real() return false, "offline" end) -- it was counted, only the answer got lost
		result(thing, "real", before)
		t.equal(#wishes("vote"), 4)
	end)
	t.test("no thing, no screen", function()
		fresh()
		travel()
		for _, why in { "loading", "offline" } do
			d.quiet()
			answers.daily = function() return false, why end
			Screens.open("Daily")
			soon(function() return Screens.now == nil end, why)
			t.equal(#d.told, 1, why); t.equal(held(), 0)
		end
		local all = State.daily
		State.daily = nil
		Screens.open("Daily"); t.equal(Screens.now, nil, "it knows nothing about today")
		State.daily = all
	end)
	local sent
	t.test("midnight while he looks, thinks and waits for the answer", function()
		fresh()
		State.set("phase", "Results"); Net.send(me, "results", ALL); Net.send(me, "rank", { n = 2, gift = 100 }) -- for the next test
		sent = os.clock()
		Line.took("rank", 2.8) -- Device keeps the big moment itself off the screen
		travel(true)
		local p = open("Daily")
		press(p.real)
		local old, new = looks[#looks], travel(false)
		t.no(old.open); t.equal(held(), 1, "the new one lies there"); t.ok(reads("Daily", Catalog.items[new.id].name)); t.ok(said("a new one"))
		soon(function() return not Ui.seen(p.yes.gui) end, "the question was about the old one")
		task.wait(LOCK - 0.1)
		choose("real")
		d.slow = true
		press(p.yes)
		new = travel(true)
		d.slow = false
		soon(function() return said("Look at it first") and p.real.on end, "this guess came too late")
		t.ok(reads("Daily", Catalog.items[new.id].name)); t.equal(held(), 1); t.no(guessed()); t.no(State.daily.done)
		-- counted a moment before midnight, the answer comes after it: he can read it in peace
		task.wait(LOCK)
		choose("real")
		answers.vote = function(real) local ok, answer = real(); travel(false) return ok, answer end
		press(p.yes)
		soon(function() return reads("Daily", "WRONG THIS TIME") and reads("Daily", "NEW ONE!") end, "the result of yesterday stays")
		t.equal(held(), 1)
		task.wait(LOCK)
		tidy("Daily", "yesterday")
		press(p.done)
		t.equal(Screens.now, "Daily"); t.ok(p.real.on); t.no(reads("Daily", "WRONG THIS TIME")); t.equal(held(), 1); t.no(guessed())
	end)
	t.test("first the new rank, then the winners", function()
		local n = shows
		Screens.close()
		for _ = 1, 40 do
			if os.clock() - sent > 2.7 then break end
			t.equal(shows, n, "the new rank still covers the screen")
			task.wait(0.05)
		end
		soon(function() return shows == n + 1 end, "now the winners")
	end)
	t.test("the camera is free again, whatever happens", function()
		fresh()
		travel()
		local function signal()
			local fns = {}
			local function add(_, fn) table.insert(fns, fn) end
			return { Connect = add, Once = add, fire = function(...) for _, fn in table.clone(fns) do task.spawn(fn, ...) end end }
		end
		local born, gone, died = signal(), signal(), signal()
		local body = { WaitForChild = function() return { Died = died } end }
		Daily.start({ CharacterAdded = born, CharacterRemoving = gone, Character = body })
		for how, fn in { closed = Screens.close, ["another mode"] = function() Screens.open("Fair") end, dead = died.fire, ["without a body"] = gone.fire, ["a new body"] = function() born.fire(body) end } do
			Screens.open("Daily"); t.equal(held(), 1, how)
			fn()
			t.equal(held(), 0, how); t.ok(Screens.now ~= "Daily", how)
			Screens.close()
		end
		here = false; Screens.open("Daily"); Screens.close(); here = true -- it arrives when he has left
		d.slow = true; Screens.open("Daily"); Screens.close(); d.slow = false -- so does the answer
		task.wait(0.15)
		t.equal(held(), 0, "too late")
	end)

	---------------------------------------------------------------- tonight's winners
	local function has(x, word) -- is it written there, also before it pops in?
		for _, q in x:GetDescendants() do if q:IsA("TextLabel") and string.find(q.Text, word, 1, true) then return true end end
		return false
	end
	t.test("the winners: every part can be missing", function()
		fresh()
		State.set("phase", "Results")
		for mask = 0, 7 do
			State.results = { day = 3 }
			for i, what in PARTS do if bit32.btest(mask, 2 ^ (i - 1)) then State.results[what] = ALL[what] end end
			Screens.open("Results")
			local body, c, w = Ui.home.ResultsScreen.Root.Panel.Body, Results.parts, State.results
			t.equal({ body.Row.Visible, body.None.Visible }, { mask > 0, mask == 0 }, mask)
			t.equal({ has(c.eyes, "Ben"), has(c.eyes, "1 right call!"), has(c.eyes, "Nobody won this") }, { w.eyes ~= nil, w.eyes ~= nil, w.eyes == nil }, mask)
			t.equal({ has(c.bluff, "YOU!"), has(c.bluff, "fooled 3 bidders!"), has(c.bluff, "No bluff tonight"), c.bluff.Crown.Visible }, { w.bluff ~= nil, w.bluff ~= nil, w.bluff == nil, w.bluff ~= nil }, mask)
			t.equal({ has(c.bargain, "Cat"), has(c.bargain, "$390"), has(c.bargain, "$1,000"), has(c.bargain, "No bargain") }, { w.bargain ~= nil, w.bargain ~= nil, w.bargain ~= nil, w.bargain == nil }, mask)
			t.no(has(c.eyes, "YOU!") or has(c.bargain, "YOU!") or c.eyes.Crown.Visible or c.bargain.Crown.Visible, "that was somebody else")
			t.equal({ c.eyes.Who.AutoLocalize, c.bluff.Who.AutoLocalize, c.bargain.Who.AutoLocalize }, { false, w.bluff ~= nil, false }, "Roblox translates YOU!, but never the name of a person")
			t.equal(c.bluff.Place.Thumb:FindFirstChildWhichIsA("Model") ~= nil, w.bluff ~= nil, "a picture of the thing"); t.equal(c.eyes.Place.Thumb:FindFirstChildWhichIsA("Model"), nil)
			for _, x in { c.eyes.Who, c.bluff.Who, c.bargain.Who } do
				local most = x:FindFirstChildOfClass("UITextSizeConstraint") -- only for somebody who has chosen bigger letters in Roblox
				t.ok(not most or most:GetAttribute("Most") == 46, "with bigger letters the names are smaller than for everybody else")
			end
		end
		State.results = nil
		Screens.open("Results"); t.ok(Ui.home.ResultsScreen.Root.Panel.Body.None.Visible, "nothing at all")
		task.wait(2 * LOCK)
		tidy("Results", "no winners")
		State.results = { eyes = ALL.eyes }
		Screens.open("Results")
		for _, what in PARTS do Results.parts[what].Visible = true end -- without the show
		tidy("Results", "one winner")
	end)
	t.test("under the winners stands what he can do next: his shelf and his next Eye Rank", function()
		fresh()
		State.set("phase", "Results")
		local body, p, dice = Ui.home.ResultsScreen.Root.Panel.Body, Results.parts, Random.new(5)
		local function give(at) local item = Forge.make(dice, { id = "boltbot", fake = false, wear = false }); Stock.add(me, item); if at then assert(Stock.move(me, item.uid, at)) end return item end
		local function low(text, note) -- this stands on the left, on a button or on a plate
			t.ok(reads("Results", text), note or text)
			t.no(Ui.seen(p.fill.gui) and Ui.seen(body.Shelf), "only one of them")
		end
		for uid in table.clone(Stock.items(me)) do Stock.remove(me, uid) end
		State.results = { eyes = ALL.eyes }
		Results.nights = 0
		Screens.open("Results")
		task.wait(2 * LOCK)
		for _, what in PARTS do p[what].Visible = true end -- without the show
		low("Buy more things\nfor your shelf!"); t.no(Ui.seen(p.fill.gui)); tidy("Results", "nothing to sell")
		local all = {}
		for i = 1, 4 do all[i] = give() end
		low("4 of 4 are empty"); t.ok(Ui.seen(p.fill.gui)); tidy("Results", "empty shelf")
		for i = 1, 3 do Stock.move(me, all[i].uid, i) end
		low("1 of 4 is empty", "it looks again")
		Results.nights = 3; State.set("shop", State.me.shop); low("1 of 4 is empty", "something to do goes before the break")
		Stock.move(me, all[4].uid, 4); low("Good time for a break!\nYour shelf sells."); tidy("Results", "break")
		for _, item in all do Stock.remove(me, item.uid) end
		low("Buy more things\nfor your shelf!", "nothing sells while he is away")
		Results.nights = 4; for i = 1, 4 do all[i] = give(i) end
		low("Full! It sells\nwhile you are away."); tidy("Results", "full shelf")
		for eye, text in { [0] = "SPOTTER: 25 to go", [24] = "SPOTTER: 1 to go", [25] = "APPRAISER: 225 to go", [800] = "MASTER: 1,200 to go", [2000] = "MASTER!", [99999] = "MASTER!" } do
			Profiles.tell(me, { eye = eye })
			t.ok(reads("Results", text), text)
			local _, _, _, far = Rules.rank(eye); t.near(body.Rank.Bar.Fill.Frame.Size.X.Scale, far, 0.001)
			tidy("Results", text)
		end
		Screens.close()
		give(); Stock.move(me, all[1].uid, "back")
		Screens.open("Results"); press(p.fill); t.equal(Screens.now, "Results", "this tap was meant for something else")
		task.wait(2 * LOCK); press(p.fill); t.equal(Screens.now, "Stock")
		local n = Results.nights
		Net.send(me, "results", ALL); t.equal(Results.nights, n + 1, "one more auction on this visit")
		Net.send(me, "results", false); Screens.close()
	end)
	t.test("somebody else was just as good: I have won too, with my own thing. And the others read how many it were", function()
		local c = Results.parts
		State.results = { eyes = { name = "Ben", by = 1, n = 4, also = { { by = 3 }, { by = me.UserId } } }, bluff = { name = "Cat", by = 2, id = "grimjaw", n = 3, also = { { by = me.UserId, id = "boltbot" } } } }
		Screens.open("Results")
		t.ok(has(c.eyes, "YOU!")); t.ok(has(c.eyes, "4 right calls!\n3 people share it!")); t.ok(has(c.bluff, "YOU!")); t.ok(has(c.bluff, "fooled 3 bidders!\n2 people share it!")); t.ok(c.eyes.Crown.Visible and c.bluff.Crown.Visible)
		t.equal(c.bluff.Place.Thumb:FindFirstChildWhichIsA("Model").Name, "boltbot"); task.wait(2 * LOCK); tidy("Results", "all of them have won"); Screens.close()
		local BARGAIN = { name = "Cat", by = 2, id = "grimjaw", price = 45, worth = 100, also = { { by = 3, id = "bleepo", price = 45, worth = 100 }, { by = me.UserId, id = "boltbot", price = 180, worth = 400 } } }
		State.results = { bargain = BARGAIN }; Screens.open("Results"); t.ok(has(c.bargain, "YOU!")); t.ok(has(c.bargain, "worth $400\npaid only $180"), "my own thing"); t.ok(c.bargain.Crown.Visible); t.equal(c.bargain.Place.Thumb:FindFirstChildWhichIsA("Model").Name, "boltbot"); Screens.close()
		BARGAIN.also[2] = nil; Screens.open("Results"); t.ok(has(c.bargain, "Cat")); t.ok(has(c.bargain, "worth $100\npaid only $45")); t.no(c.bargain.Crown.Visible); Screens.close()
		State.results = { eyes = { name = "WWWWWWWWWWWWWWWWWWWW", by = 1, n = 4, also = { { by = 3 }, { by = 4 } } } }
		Screens.open("Results"); t.ok(has(c.eyes, "WWWWWWWWWWWWWWWWWWWW")); t.ok(has(c.eyes, "3 people share it!")); t.no(c.eyes.Crown.Visible); task.wait(2 * LOCK); tidy("Results", "others have won"); Screens.close()
	end)
	t.test("the show, with the longest names and the biggest numbers", function()
		State.results = { eyes = { name = "WWWWWWWWWWWWWWWWWWWW", n = 5 }, bluff = { name = "Patrick_Grandmaster7", id = "patrickgrandmaster", n = 12 }, bargain = { name = "Ann", by = me.UserId, id = "machinoman", price = 1234500, worth = 2345600 } }
		table.clear(heard)
		Screens.open("Results")
		local c = Results.parts
		t.no(Ui.seen(c.eyes) or Ui.seen(c.bluff) or Ui.seen(c.bargain), "one after another")
		soon(function() return Ui.seen(c.eyes) end)
		t.no(Ui.seen(c.bluff) or Ui.seen(c.bargain))
		soon(function() return Ui.seen(c.bluff) and Ui.seen(c.bargain) end)
		t.ok(table.find(heard, "win"), "one of them is me")
		task.wait(LOCK)
		tidy("Results", "winners")
		press(c.done)
		t.equal(Screens.now, nil, "one tap")
		Net.send(me, "results", ALL) -- the next ones come too late: the last test looks if they stay away
		State.set("phase", "Shop")
	end)
	local late = shows

	---------------------------------------------------------------- the settings
	local loud -- what Sounds hears
	State.on("settings", function(s) loud = { s.music, s.sound, s.voice, s.buzz } end)
	local function numbers() -- what stands there. The word and the studs have to say the same
		local out = {}
		for i, what in { "music", "sound", "voice" } do
			local mid, lit = Ui.home.SettingsScreen.Root.Panel.Body[what].Middle, 0
			for n = 1, 10 do if mid.Bar["Stud" .. n].BackgroundColor3 ~= Ui.C.navydark then lit += 1 end end
			t.equal(mid.Number.Text, lit == 0 and "OFF" or tostring(lit))
			out[i] = lit
		end
		out[4] = reads("Settings", "SHAKE: ON"); t.equal(reads("Settings", "SHAKE: OFF"), not out[4])
		return out
	end
	local function times(n, b) for _ = 1, n do press(b) end end
	t.test("settings: heard at once, told once", function()
		fresh()
		Screens.open("Settings")
		local p = Screens.get("Settings").parts
		for _, name in { "musicmore", "voiceless", "buzz", "hints", "done" } do press(p[name]) end
		t.equal(numbers(), { 5, 8, 8, true }, "the press that opened it does not count"); t.equal(Screens.now, "Settings")
		task.wait(LOCK)
		times(3, p.musicmore); t.equal(loud, { 8, 8, 8, true })
		task.wait(0.2)
		press(p.soundless); t.equal(heard[#heard], "pop", "so loud is it now")
		press(p.voicemore); t.equal(heard[#heard], "talk", "somebody speaks")
		press(p.buzz)
		t.equal(numbers(), { 8, 7, 9, false }); t.equal(loud, { 8, 7, 9, false })
		task.wait(0.35)
		t.equal(#wishes("settings"), 0, "he is still pressing")
		task.wait(0.35)
		t.equal(wishes("settings"), { { music = 8, sound = 7, voice = 9, buzz = false } }, "all four together, once"); t.equal(Profiles.get(me).settings, { music = 8, sound = 7, voice = 9, buzz = false }); t.equal(numbers(), { 8, 7, 9, false })
		times(4, p.musicmore); times(9, p.soundless); times(3, p.voicemore)
		t.equal(numbers(), { 10, 0, 10, false }, "0 to 10"); t.no(p.musicmore.on or p.soundless.on or p.voicemore.on); t.ok(p.musicless.on and p.soundmore.on and p.voiceless.on)
		tidy("Settings", "settings")
		press(p.buzz)
		press(p.done)
		t.equal(wishes("settings")[2], { music = 10, sound = 0, voice = 10, buzz = true }, "closed right after a tap")
		t.equal(Profiles.get(me).settings, { music = 10, sound = 0, voice = 10, buzz = true }); t.equal(State.settings, nil, "the truth stays in State.me")
		open("Settings")
		t.ok(chosen == p.musicless, "a controller does not start on a gray button")
		press(p.musicless); press(p.musicmore); press(p.buzz); press(p.buzz)
		Screens.close()
		task.wait(0.3)
		t.equal(#wishes("settings"), 2, "there and back again: nothing to tell. And nothing twice")
	end)
	t.test("settings: slow answers, refused, and what the server says", function()
		fresh()
		d.slow = true
		local p = open("Settings")
		press(p.musicless)
		task.wait(0.7)
		t.equal(#wishes("settings"), 1)
		press(p.musicless); t.equal(numbers(), { 8, 0, 10, true })
		d.slow = false -- the answer to the first one comes while he goes on
		soon(function() return State.me.settings.music == 9 end)
		task.wait()
		t.equal(numbers(), { 8, 0, 10, true }, "nothing jumps back"); t.equal(loud, { 8, 0, 10, true })
		d.slow = true
		Screens.close()
		open("Settings"); press(p.musicmore) -- 9 again, that is what the server still says
		Screens.close()
		d.slow = false
		soon(function() return #wishes("settings") == 3 and Profiles.get(me).settings.music == 9 and loud[1] == 9 end, "his last word counts")
		answers.settings = function() return false, "offline" end
		open("Settings")
		times(5, p.soundmore); press(p.buzz); t.equal(loud, { 9, 5, 10, false })
		Screens.close()
		t.ok(said("No answer")); t.equal(loud, { 9, 0, 10, true }, "refused")
		Profiles.tell(me, { settings = { music = 2, sound = 3, voice = 4, buzz = false } })
		local n = listeners
		Screens.open("Settings")
		t.equal(numbers(), { 2, 3, 4, false }); t.equal(loud, { 2, 3, 4, false }); t.equal(listeners, n)
		Profiles.tell(me, { settings = { music = 2 } }); t.equal(numbers(), { 2, 8, 8, true }, "what the server does not say is as usual")
	end)
	t.test("settings: all the hints come once more", function()
		fresh()
		local p, slow = open("Settings"), true
		answers.hint = function() while slow do task.wait() end return true end
		press(p.hints); t.no(p.hints.on, "gray until the answer is there"); press(p.hints); t.equal(#d.told, 0)
		slow = false
		soon(function() return said("They come back!") end); t.ok(p.hints.on); t.equal(wishes("hint"), { {} }, "all of them, asked once")
		for why, words in { loading = "It is not ready yet", offline = "No answer", ["Not now, please!"] = "Not now, please!" } do
			d.quiet()
			answers.hint = function() return false, why end
			task.wait(0.13); press(p.hints)
			soon(function() return said(words) end, words); t.equal(#d.told, 1, "said once"); t.ok(p.hints.on)
		end
		t.equal(#wishes("settings"), 0)
	end)
	t.test("nobody wants to see the winners of yesterday", function() t.equal(shows, late); t.equal(d.secret, nil) end)
	Screens.close()
end
