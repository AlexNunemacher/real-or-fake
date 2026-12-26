-- YOUR SHOP IS OPEN, the window at the end of the lesson: it waits for its turn, it says the truth about the next auction, every button does what stands on it, and the server hears that it was closed, on whatever way.
-- The answers of the server are played by a few lines here, the message comes by hand
local Game = game:GetService("ReplicatedStorage").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Device, Walls = require(script.Parent.Device), require(script.Parent.Walls)
local EARLY = 0.7 -- so long the window does not listen when it is new
local ALONE = "First 2 customers. Then the auction!"

return function(t)
	local Net = require(Game.Net)
	local may = true -- does the stage take him?
	Net.handle("stand", {}, function() return may end)
	Net.handle("go", { to = "word" }, function() return true end)
	Net.handle("tut", { act = "word" }, function() return true end)
	local d = Device.new(t, { screens = { "Open", "Settings" } })
	local Ui, State, Screens, press, soon, wishes = d.Ui, d.State, d.Screens, d.press, d.soon, d.wishes
	local Open, Hud, walls = Screens.get("Open"), require(Client.Hud), Walls.new(d)
	local parts = Open.parts
	local heard, flown, far, others, chosen, day = {}, {}, false, false, nil, 0
	function Ui.show(x, is) x.Visible = is end
	function Ui.sound(name) table.insert(heard, name) end
	function Ui.choose(b) chosen = b end
	function d.Toasts.fly(n, from) table.insert(flown, { n = n, from = from }) end
	Hud.start(); d.Toasts.start(); Open.start()
	function Hud.far() return far end
	local truth = Open.others
	function Open.others() return others end

	local function news(v) Net.send(d.me, "open", v or {}) end
	local function comes(v)
		news(v)
		soon(function() return Screens.now == "Open" end, "it is its turn", 4)
		task.wait()
	end
	local function reads(text) return d.reads("Open", text) end
	local function cross() return d.buttons[Screens.cross()] end
	local function papers() local n = 0; for _, x in Ui.home.OpenScreen.Root:GetChildren() do if x.Name == "Confetti" then n += 1 end end return n end
	local function closed(note) soon(function() return Screens.now == nil end, note); t.equal(wishes("tut"), { { act = "open" } }, note) end
	local function again(phase) -- a quiet market day, nothing on the screen
		Screens.close()
		day += 1; State.set("day", day); State.set("lot", nil); State.set("lotMe", nil); State.set("phase", phase or "Shop"); workspace:SetAttribute("NextAuction", State.now() + 200)
		may, far, others, d.slow = true, false, false, false
		task.wait(); d.quiet(); table.clear(heard); table.clear(flown)
	end

	t.test("he has done the whole lesson: what he has got, and what happens now, soon and always", function()
		again(); comes({ gift = 100, party = true })
		for _, text in { "WELL DONE!", "+$100", "NOW", "Serve your customers!", "SOON", ALONE, "ALWAYS", "Your shop sells while you are away!", "OPEN MY SHOP!" } do t.ok(reads(text), text) end
		t.no(Ui.seen(parts.shop.gui)); t.equal(chosen, parts.main, "a controller starts here")
		t.ok(table.find(heard, "fanfare")); t.ok(papers() > 0)
		soon(function() return #flown > 0 end, "the coins fly"); t.equal(flown[1].n, 10)
		local plate = walls.area(Ui.home.OpenScreen:FindFirstChild("Gift", true))
		t.ok(walls.inside({ flown[1].from.X, flown[1].from.Y, flown[1].from.X, flown[1].from.Y }, plate, 1), "out of the plate with the number")
		soon(function() return papers() == 0 end, "nothing is left of the party", 7); t.equal(#flown, 1)
	end)
	t.test("he has skipped it, or he comes back later: no gift and no party", function()
		again(); comes(); t.ok(reads("YOUR SHOP IS OPEN!")); t.no(reads("+$")); t.no(reads("WELL DONE!"))
		task.wait(EARLY); t.equal(papers(), 0); t.equal(#flown, 0); t.no(table.find(heard, "fanfare"))
	end)
	t.test("never over something else, and only once", function()
		again(); d.open("Settings"); news(); task.wait(0.2); news({ party = true })
		task.wait(1.5); t.equal(Screens.now, "Settings"); Screens.close()
		soon(function() return Screens.now == "Open" end, "now", 4); t.ok(reads("WELL DONE!"), "the newer one"); Screens.close()
		task.wait(2); t.equal(Screens.now, nil)
		State.set("lot", { stage = "bid", n = 1, of = 2, ends = State.now() + 9, run = "practice" }); State.set("lotMe", { run = "practice" }); news(); task.wait(1.6); t.equal(Screens.now, nil, "he is at an auction")
		State.set("lotMe", nil); State.set("lot", nil); soon(function() return Screens.now == "Open" end, "it is over", 4)
	end)
	t.test("a tap that was meant for something else does nothing", function()
		again(); comes(); press(parts.main); press(cross()); task.wait(0.1); t.equal(Screens.now, "Open"); t.equal(wishes("tut"), {})
		task.wait(EARLY); press(parts.main); closed("now it counts")
	end)
	t.test("every way out: the server hears it, and OPEN MY SHOP! brings him home when he is far away", function()
		again(); comes(); task.wait(EARLY); press(parts.main); closed("the button"); t.equal(wishes("go"), {}, "he is at home")
		again(); far = true; comes(); task.wait(EARLY); press(cross()); closed("the cross"); t.equal(wishes("go"), {}, "he only wants to look around")
		again(); far = true; comes(); task.wait(EARLY); press(parts.main); closed("the button"); t.equal(wishes("go"), { { to = "shop" } })
		again(); comes(); Screens.open("Settings"); soon(function() return #wishes("tut") == 1 end, "something else has opened")
	end)
	t.test("the auction can be reached now: the big button leads there, the other one home", function()
		again("Bell"); far = true; comes(); t.ok(reads("The auction is on!")); t.no(reads(ALONE)); t.ok(reads("GO TO THE AUCTION!")); t.ok(Ui.seen(parts.shop.gui))
		task.wait(EARLY); press(parts.main); closed("he goes there"); t.equal(#wishes("stand"), 1); t.equal(wishes("go"), {}); t.ok(Hud.waits(), "no goal and no hand sends him there again")
		again("Bell"); far = true; comes(); task.wait(EARLY); press(parts.shop); closed("home"); t.equal(#wishes("stand"), 0); t.equal(wishes("go"), { { to = "shop" } })
	end)
	t.test("the stage says no, or answers late", function()
		again("Bell"); may = false; comes(); task.wait(EARLY); press(parts.main); task.wait(0.2); t.equal(Screens.now, "Open"); t.ok(parts.main.on); t.equal(wishes("tut"), {}); t.no(Hud.waits())
		may, d.slow = true, true; press(parts.main); task.wait(0.2); t.no(parts.main.on, "he is on his way"); press(parts.main); t.equal(#wishes("stand"), 2, "never twice")
		d.slow = false; closed("now")
	end)
	t.test("the market day goes on while he reads: the button changes, and the finger that was on its way does nothing", function()
		again(); comes(); task.wait(EARLY)
		State.set("phase", "Bell"); t.ok(reads("GO TO THE AUCTION!")); press(parts.main); task.wait(0.1); t.equal(Screens.now, "Open"); t.equal(#wishes("stand"), 0)
		State.set("phase", "Auction"); State.set("lot", { stage = "bid", n = 5, of = 5, ends = State.now() + 9, run = "big" }); t.ok(reads("OPEN MY SHOP!"), "too late for the last thing"); t.no(Ui.seen(parts.shop.gui)); t.ok(reads(ALONE))
		task.wait(EARLY); press(parts.main); closed("home")
	end)
	t.test("SOON is the truth: alone the clock waits for his customers, with others here it runs", function()
		again(); comes(); t.ok(reads(ALONE))
		workspace:SetAttribute("NextAuction", State.now() + 92.5); others = true
		soon(function() return reads("Auction in 1:32") end, "somebody has come"); soon(function() return reads("Auction in 1:31") end, "it runs", 3)
		others = false; soon(function() return reads(ALONE) end, "he is alone again")
		others = true; workspace:SetAttribute("NextAuction", State.now() - 20); State.set("phase", "Results"); soon(function() return reads(ALONE) end, "nobody knows yet when the next one begins")
		State.set("phase", "Shop"); workspace:SetAttribute("Waits", true); t.no(truth(), "only beginners, two or eight of them: the clock stands still"); workspace:SetAttribute("Waits", nil); t.ok(truth())
	end)
	t.test("on every screen: all of it can be read and pressed", function()
		function Ui.pop() end
		local bad = {}
		for name, size in Walls.sizes do
			again(); walls.screen(size)
			comes({ gift = 100, party = true }); task.wait(); task.wait(); walls.tidy("Open", name .. ", after the lesson", bad); Screens.close()
			again(); others = true; comes(); task.wait(); task.wait(); walls.tidy("Open", name .. ", with others", bad); Screens.close()
			again("Bell"); comes({ gift = 100 }); task.wait(); task.wait(); walls.tidy("Open", name .. ", the bell rings", bad); Screens.close()
		end
		t.equal(bad, {})
	end)
end
