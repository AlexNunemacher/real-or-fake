-- The auction window on the device: my sentences, page by page, the throws after the stamp, and what the end of a show leaves behind.
-- The news about the item is made up here, in the same shape as Run:view() and Run:mine() in Server/AuctionRun
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game
local Device, Walls = require(script.Parent.Device), require(script.Parent.Walls)

return function(t)
	local Config, Lines, Net, Profiles = require(Game.Config), require(Game.Lines), require(Game.Net), require(Server.Profiles)
	local SHOW = Config.SHOW
	local no -- what the server answers: nil = yes, or a reason
	for _, name in { "line", "throw", "call", "bid", "skip", "lotTest" } do Net.handle(name, { n = "int?", what = "word?", fake = "bool?", price = "int?", tool = "word?" }, function() return no == nil, no end) end
	local d = Device.new(t, { screens = { "Auction" }, start = { require(Server.Stock) } })
	local me, Ui, State, Screens = d.me, d.Ui, d.State, d.Screens
	local press, soon, said, quiet, wishes = d.press, d.soon, d.said, d.quiet, d.wishes
	local walls = Walls.new(d)
	local Throws = require(game:GetService("StarterPlayer").StarterPlayerScripts.Game.Throws)
	local Auction = Screens.get("Auction")
	local parts, thrown, fly = Auction.parts, {}, Throws.fly
	function Throws.fly(what) table.insert(thrown, what) end
	local chosen -- where a controller stands
	function Ui.choose(b) chosen = b end
	Auction.start(); Throws.start()

	local three, many = { "It was my grandpa's!", "Look how it shines!", "Only one in the world!" }, {}
	for i = 1, 13 do many[i] = "Sentence " .. i end
	local n = 0
	local function item(stage, own, lot, mine) -- the news about one item, first for everybody, then for me
		local v = { run = "big", n = n, of = 5, stage = stage, ends = State.now() + 12, id = "boltbot", level = "Common", seller = own and "Ann" or "Rita", sellerId = own and me.UserId or "bot1", calls = 1, callers = 2, small = 20, big = 40,
			people = { { id = me.UserId, name = "Ann", spot = 1 }, { id = "bot1", name = "Rita", spot = 2 } } }
		for k, x in lot or {} do v[k] = x end
		local m = { run = "big", n = n, mine = own, tests = {}, left = 2, purse = 300 }
		for k, x in mine or {} do m[k] = x end
		Net.send(me, "lot", v); Net.send(me, "lotMe", m)
	end
	local function new(...) n += 1; item(...) end
	local function lines() -- what stands on the three buttons, "-" = not there
		local out = {}
		for i = 1, 3 do local b = parts["line" .. i]; out[i] = Ui.seen(b.gui) and b.label.Text or "-" end
		return out
	end
	local function buttons() local out = {}; for _, what in SHOW.throws do if Ui.seen(parts[what] and parts[what].gui or Throws.parts[what].gui) then table.insert(out, what) end end return out end
	local function reads(text) return d.reads("Auction", text) end
	local function throws(k) Profiles.tell(me, { extra = { throws = k, hosts = 0, owns = {}, show = {}, look = {}, waits = 0 } }) end
	local TRUTH = { stage = "reveal", said = {}, fooled = 0, caught = 0 }
	local function stamp(o, mine) local v = table.clone(TRUTH); for k, x in o do v[k] = x end; item("reveal", false, v, mine or { call = "real", right = true, coins = 40, eye = 10, row = 1, next = 60 }) end

	t.test("three sentences: no other page", function()
		new("inspect", true, nil, { lines = three })
		soon(function() return Screens.now == "Auction" end)
		t.equal(lines(), three); t.no(Ui.seen(parts.other.gui)); t.no(Ui.seen(parts.real.gui))
	end)
	t.test("thirteen sentences: page by page, and the server hears the right number", function()
		new("inspect", true, nil, { lines = many })
		soon(function() return lines()[1] == "Sentence 1" end)
		press(parts.other); t.equal(lines(), { "Sentence 4", "Sentence 5", "Sentence 6" })
		quiet(); press(parts.line2); t.equal(wishes("line"), { { n = 5 } })
		press(parts.other); press(parts.other); press(parts.other); t.equal(lines(), { "Sentence 13", "-", "-" })
		press(parts.other); t.equal(lines(), { "Sentence 1", "Sentence 2", "Sentence 3" })
		press(parts.other); item("inspect", true, { calls = 2 }, { lines = many }); t.equal(lines()[1], "Sentence 4", "other news about the same item turn no page")
		item("inspect", true, { line = "Sentence 5" }, { lines = many }); t.equal(lines(), { "-", "-", "-" }); t.no(Ui.seen(parts.other.gui)); t.ok(reads("Ann: Sentence 5"))
		new("inspect", true, nil, { lines = many }); t.equal(lines()[1], "Sentence 1", "a new item begins at the first page")
		item("bid", true, nil, { lines = many }); t.equal(lines(), { "-", "-", "-" }); t.no(Ui.seen(parts.other.gui))
	end)
	t.test("a controller always starts on a button that is there", function()
		new("inspect", true, nil, { lines = many }); soon(function() return lines()[1] == "Sentence 1" end); t.equal(chosen, parts.line1)
		chosen = parts.line3; item("inspect", true, { calls = 2 }, { lines = many }); t.equal(chosen, parts.line3, "other news do not take him away")
		press(parts.other); t.equal(chosen, parts.line1); item("inspect", true, { line = "Sentence 5" }, { lines = many }); t.equal(chosen, nil, "he has said something")
		item("bid", true, nil, { lines = many }); t.equal(chosen, nil, "nobody bids on his own item")
		new("inspect", false); t.equal(chosen, parts.real); item("bid", false, nil, { call = "real" }); t.equal(chosen, parts.bid); stamp({ truth = "real" }); t.equal(chosen, nil)
	end)
	t.test("the real sentences fit on the buttons", function()
		for _, list in Lines.all.more and { Lines.all.more } or {} do for _, text in list do t.ok(#text <= 44, text) end end
	end)
	t.test("after the stamp everybody reads who was wrong, real players too", function()
		local people = { { id = me.UserId, name = "Ann", spot = 1 }, { id = 77, name = "Ben", spot = 2 }, { id = "bot1", name = "Rita", spot = 3 } }
		local function after(o, mine, text) new("inspect", false); o.people, mine.row, mine.next = people, 0, 40; stamp(o, mine); soon(function() return reads(text) end, text, 5) end -- the stamp falls, then the word, then this
		after({ truth = "fake", tier = "Lazy", fooled = 1, said = { [tostring(me.UserId)] = "fake", ["77"] = "real", bot1 = "fake" } }, { call = "fake", right = true }, "Fooled: Ben.")
		after({ truth = "fake", tier = "Lazy", fooled = 2, said = { [tostring(me.UserId)] = "real", ["77"] = "fake", bot1 = "real" } }, { call = "real", right = false }, "Fooled: Ann, Rita.") -- in the running game it is "you" and not my name
		after({ truth = "real", said = { [tostring(me.UserId)] = "real", ["77"] = "fake" } }, { call = "real", right = true }, "Did not believe it: Ben.")
		after({ truth = "real", said = { [tostring(me.UserId)] = "real", ["77"] = "real", bot1 = "real" } }, { call = "real", right = true }, "Nobody was wrong. Wow!")
	end)
	t.test("without throws nobody is asked for anything", function()
		throws(0)
		new("inspect", false); stamp({ truth = "real" })
		soon(function() return reads("IT IS REAL!") end); t.equal(buttons(), {})
	end)
	t.test("three throws for one item, and a tomato only at a busted fake", function()
		throws(5); quiet()
		new("inspect", false); t.equal(buttons(), {}); stamp({ truth = "real" }); t.equal(buttons(), {}, "the big stamp falls first")
		soon(function() return #buttons() > 0 end); t.equal(buttons(), { "rose", "confetti" }); t.ok(reads("You have 5"))
		press(Throws.parts.rose); press(Throws.parts.confetti); press(Throws.parts.rose); press(Throws.parts.rose)
		t.equal(wishes("throw"), { { what = "rose" }, { what = "confetti" }, { what = "rose" } }); t.ok(said("That is enough for this one!"))
		throws(2); t.ok(reads("You have 2"))
		new("inspect", false); soon(function() return #buttons() == 0 end, "the next item comes")
		stamp({ truth = "fake", tier = "Lazy", busted = true, flaws = { count = "Only 5 big rivets" } })
		soon(function() return #buttons() > 0 end); t.equal(buttons(), { "rose", "confetti", "tomato" })
		quiet(); no = "You have no throws left!"
		press(Throws.parts.tomato); t.ok(said("You have no throws left!")); no = nil
		for _ = 1, 3 do press(Throws.parts.tomato) end; t.equal(#wishes("throw"), 4, "a no does not count")
		throws(0); t.ok(reads("You have 0")); quiet(); press(Throws.parts.rose); t.equal(wishes("throw"), {})
	end)
	t.test("everybody sees what somebody throws, but only when he is near", function()
		local cam = workspace.CurrentCamera.CFrame
		Net.send(me, "throw", { by = 5, what = "anvil", n = n }); t.equal(thrown, {})
		local near = (cam.Position - Vector3.new(0, 9, -112)).Magnitude < 230 and 1 or 0
		Net.send(me, "throw", { by = 5, what = "tomato", n = n }); t.equal(#thrown, near)
		Net.send(me, "throw", { by = 5, what = "tomato", n = n - 1 }); t.equal(#thrown, near, "this one was for the item before")
	end)
	t.test("what is still in the air when the next item comes does not land on it", function()
		local pattern, m = Throws.pattern, nil
		function Throws.pattern() return { Clone = function() m = Instance.new("Model"); Instance.new("Part", m).Anchored = true; return m end } end
		fly("rose", Vector3.new(0, 9, -80)); local first = m; t.ok(first.Parent); task.wait(0.1); t.ok(first.Parent, "it flies")
		new("inspect", false); soon(function() return first.Parent == nil end)
		fly("rose", Vector3.new(0, 9, -80)); local second = m; task.wait(1); t.ok(second.Parent, "a rose lies on the stage"); new("inspect", false); soon(function() return second.Parent == nil end)
		Throws.pattern = pattern
	end)
	t.test("the show is over: the window closes, and nothing stays in the memory of the device", function()
		Net.send(me, "lot", false); Net.send(me, "lotMe", false)
		soon(function() return Screens.now == nil end); t.equal(State.lot, nil); t.equal(State.lotMe, nil); t.equal(buttons(), {})
		State.phase = "Auction"; t.no(State.stage()); State.phase = "Bell"; t.ok(State.stage(), "there is no show, but the bell rings")
	end)
	function Ui.show(x, is) x.Visible = is end -- from here on without the little jump: only the finished window can be measured
	for name, size in Walls.sizes do
		t.test("nothing lies on something else on " .. name, function()
			walls.screen(size)
			local bad, root = {}, nil
			local function look(note)
				task.wait(); task.wait()
				root = Ui.home.AuctionScreen.Root
				local seen = {}
				for _, x in root:GetDescendants() do if (x:IsA("TextButton") and x.Name ~= "Glass" or x.Name == "Word" or x.Name == "Result" or x.Name == "Head" or x.Name == "Bubble" or x.Name == "Low") and Ui.seen(x) then table.insert(seen, x) end end
				for i, a in seen do
					if not walls.inside(walls.area(a), walls.area(root), 0) then table.insert(bad, note .. ": " .. a.Name .. " is outside of the screen") end
					for j = i + 1, #seen do
						local b = seen[j]
						if not a:IsDescendantOf(b) and not b:IsDescendantOf(a) and walls.touch(walls.area(a), walls.area(b), 1) then table.insert(bad, note .. ": " .. a.Name .. " and " .. b.Name) end
					end
				end
			end
			new("inspect", true, nil, { lines = many }); look("my own item")
			new("inspect", false, { line = "Sentence 5" }); look("looking")
			item("bid", false, { line = "Sentence 5", top = 40, topId = "bot1", topName = "Rita" }, { call = "real" }); look("bidding")
			throws(1250)
			stamp({ truth = "fake", tier = "Good", busted = true, flaws = {} }); soon(function() return #buttons() == 3 end); task.wait(1.6); look("throwing")
			Net.send(me, "lot", false); Net.send(me, "lotMe", false)
			t.equal(bad, {})
		end)
	end
	t.test("no message told him more than he may know", function() t.equal(d.secret, nil) end)
end
