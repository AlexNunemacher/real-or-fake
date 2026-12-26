-- Who comes first on the screen: never two things in the same moment, the important one first, nothing covers the stamp, and whatever is too late does not come at all
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Game = game:GetService("ReplicatedStorage").Game

return function(t)
	local Config, Ui = require(Game.Config), require(Client.Ui)
	Ui.home = Instance.new("Folder", workspace.GameTest)
	function Ui.sound() end
	local State, Screens, Line = require(Client.State), require(Client.Screens), require(Client.Line)
	for _, q in { { "Results", false }, { "Stock", false }, { "Counter", true } } do Screens.add({ name = q[1], mode = q[2], build = function() end, open = function() end }) end
	function Screens.walk() end
	Line.start(); Line.start()
	local GAP = 1.2
	local came, waiting = {}, 0 -- { { kind, when } }
	local function ask(kind, o)
		waiting += 1
		task.spawn(function()
			local yes = Line.turn(kind, o)
			waiting -= 1
			table.insert(came, { yes and kind or "no " .. kind, os.clock() })
		end)
	end
	local function names() local out = {}; for i, q in came do out[i] = q[1] end return out end
	local function soon(n, seconds) local till = os.clock() + seconds; while #came < n and os.clock() < till do task.wait() end; t.equal(#came, n, table.concat(names(), ", ")) end
	local function fresh() -- everybody from the case before has come, and the rest after it is over
		Line.hold(0)
		for _, k in { "rank", "window", "hint", "news", "late" } do Line.took(k, 0) end
		local till = os.clock() + 9
		while waiting > 0 and os.clock() < till do task.wait() end
		t.equal(waiting, 0, "somebody still waits"); table.clear(came); task.wait(GAP + 0.05)
	end

	t.test("nothing else is there: it comes at once", function()
		ask("news"); t.equal(names(), { "news" })
		ask("news"); t.equal(#came, 1, "the second one a little later"); soon(2, 2)
		t.ok(came[2][2] - came[1][2] >= GAP)
	end)
	t.test("the important one first, and never two in the same moment", function()
		fresh()
		Line.hold(0.4)
		for _, kind in { "card", "late", "news", "window", "rank" } do ask(kind) end
		t.equal(#came, 0, "a stamp is about to fall"); t.ok(Line.quiet()); t.no(Line.free("now"))
		soon(5, 9)
		t.equal(names(), { "rank", "window", "news", "late", "card" })
		for i = 2, #came do t.ok(came[i][2] - came[i - 1][2] >= GAP, i) end
	end)
	t.test("what stands on the screen keeps the others away", function()
		fresh()
		Line.took("rank", 1.5)
		local from = os.clock()
		ask("window"); ask("news")
		t.no(Line.free("hint")); t.no(Line.stays("hint"), "a hint makes room for something big"); t.ok(Line.free("now"), "the bell does not wait")
		soon(1, 4); t.equal(came[1][1], "window"); t.ok(came[1][2] - from >= 1.5 + GAP - 0.05)
		fresh()
		Line.took("hint", 1); ask("news"); task.wait(0.5); t.equal(#came, 0, "he reads the hint first"); t.ok(Line.stays("hint"), "a message does not push it away")
		Line.took("hint", 60); task.wait(0.2); t.equal(#came, 0)
		Line.took("hint", 0); local gone = os.clock(); soon(1, 2); t.ok(came[1][2] - gone >= GAP - 0.05, "a little rest after it, however long it was meant to stay")
		fresh()
		Line.took("news", 1); t.no(Line.free("hint")); ask("late"); ask("rank"); soon(1, 1); t.equal(came[1][1], "rank", "it lies in the middle, messages at the top"); t.equal(#came, 1)
		soon(2, 3)
	end)
	t.test("a new rank waits until the auction is over, and the messages do not wait for it", function()
		fresh()
		State.lot, State.lotMe = { run = "big", n = 1, of = 5, stage = "bid" }, {}
		ask("rank"); ask("window"); ask("news")
		soon(1, 0.5); t.equal(names(), { "news" }); t.ok(Line.stays("hint"), "neither does a hint")
		State.lot = { run = "big", n = 5, of = 5, stage = "over" }
		soon(3, 4); t.equal(names(), { "news", "rank", "window" })
		State.lot, State.lotMe = nil, nil
	end)
	t.test("the stamp has the stage for itself", function()
		fresh()
		local lot = { run = "big", n = 2, of = 5, stage = "reveal" }
		State.lotMe = {}
		State.set("lot", lot)
		ask("news"); t.ok(Line.quiet(), "the drums"); t.no(Line.free("now"))
		local told = table.clone(lot)
		told.truth = "fake"
		State.set("lot", told)
		task.wait(Config.LOT.FALL + Config.LOT.REST - 0.4); t.equal(#came, 0, "it is only falling")
		soon(1, 1); t.no(Line.quiet())
		State.lotMe = nil
		State.set("lot", nil)
		t.no(Line.quiet(), "who is not there does not wait")
	end)
	t.test("windows: his own do not keep the messages away, those that open by themselves do", function()
		fresh()
		Screens.open("Stock"); ask("window"); ask("rank"); ask("news")
		soon(1, 0.5); t.equal(names(), { "news" }); t.no(Line.free("hint"), "no hint over a window")
		Screens.close(); soon(3, 5); t.equal(names(), { "news", "rank", "window" })
		fresh()
		Screens.open("Results"); ask("news"); ask("late"); task.wait(0.5); t.equal(#came, 0)
		Screens.close(); task.wait(GAP - 0.2); t.equal(#came, 0, "a little rest"); soon(2, 4); t.equal(names(), { "news", "late" })
		fresh()
		Screens.open("Counter"); t.ok(Line.free("hint"), "in a talk he needs them most"); ask("window"); ask("news"); soon(1, 0.5); t.equal(names(), { "news" }); Screens.close(); soon(2, 3)
	end)
	t.test("he has his place at the auction: no window opens now, his first item would tear it away", function()
		fresh()
		local Hud, waits = require(Client.Hud), true
		local was = Hud.waits
		function Hud.waits() return waits end
		ask("window"); ask("card"); ask("news"); soon(1, 0.5); task.wait(1.5); t.equal(names(), { "news" }, "a message is no window")
		waits = false; soon(3, 5); t.equal(names(), { "news", "window", "card" })
		Hud.waits = was
	end)
	t.test("too late, or not true any more: it does not come", function()
		fresh()
		Line.hold(1)
		local true_ = true
		ask("news", { life = 0.3 }); ask("rank", { still = function() return true_ end }); ask("window")
		soon(1, 0.8); t.equal(names(), { "no news" })
		true_ = false; soon(3, 2); t.equal(names(), { "no news", "no rank", "window" })
		fresh()
		local ok = pcall(Line.turn, "rank", { still = function() error("on purpose") end })
		t.no(ok); ask("news"); t.equal(names(), { "news" }, "a broken one stands in nobody's way")
	end)
end
