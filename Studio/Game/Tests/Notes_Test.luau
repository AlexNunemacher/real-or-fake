--[[
	The notes for the test day (Server/Notes): do the numbers in the log fit to what has happened?
	1  Every number by itself: the test tells the events        2  A whole server with four people for two market days: the lines fit to what the numbers-players have done
]]
local Server = game:GetService("ServerScriptService").Game
return function(t)
	local Fake, World = require(script.Parent.Fake), require(script.Parent.World)
	local Bus, Notes = require(Server.Bus), require(Server.Notes)
	local now, said = 100, {}
	function Notes.time() return now end
	function Notes.say(text) table.insert(said, text) end
	local room = Notes.room()
	function Notes.room() return 50 end
	Notes.start()
	function Notes.room() return 8 end
	local fire = Bus.fire
	local function heard() local out = table.clone(said); table.clear(said); return out end
	local function step(p, name, after) now += after; fire("step1", p, name) end
	local function talk(p, how, fake, tip) fire("over", p, { over = { how = how }, item = { fake = fake and { tier = "Good" } or nil }, tip = tip }) end
	local function come(name) local p = Fake.player(name); fire("step1", p, "joined"); fire("ready", p, {}); return p end
	local function line(name) for _, text in Notes.lines() do if string.find(text, name .. ":", 1, true) == 1 then return text end end; return nil end

	t.test("Roblox lets in more people than there are shops: the first line of the server says so", function()
		local first = heard()
		t.equal(#first, 1); t.ok(string.find(first[1], "50 people may come in here, but there are only 8 shops", 1, true), first[1])
		t.equal(room, 0, "the file on the PC says nothing")
	end)

	t.test("the first visit: how long until the robot, until his shop is open, and which step was the slowest", function()
		local ann = come("Ann"); t.equal(line("Ann"), "Ann: here 0:00 | his last step: joined")
		step(ann, "ready", 5); step(ann, "serve", 9); step(ann, "pointed", 12); step(ann, "robot", 20); t.equal(line("Ann"), "Ann: here 0:46 | robot 0:41 | slowest step: robot 0:20 | his last step: robot")
		step(ann, "shelf", 15); step(ann, "buy", 10); step(ann, "lot", 65); step(ann, "auction", 30); step(ann, "open", 4)
		t.equal(line("Ann"), "Ann: here 2:50 | robot 0:41 | shop open 2:45 | slowest step: lot 1:05 | his last step: open")
		step(ann, "guest1", 30); step(ann, "guest2", 40); step(ann, "night", 200); t.equal(line("Ann"), "Ann: here 7:20 | robot 0:41 | shop open 2:45 | slowest step: lot 1:05", "waiting for the auction is no trouble")
	end)

	t.test("what is a right call, and what is none", function()
		local ben = come("Ben")
		for _, how in { "refused", "left", "time" } do talk(ben, how, true); talk(ben, how, false) end
		talk(ben, "bought", true, "worn"); ben:SetAttribute("Learning", true); talk(ben, "bought", false); fire("called", ben, false, {}, "lot"); ben:SetAttribute("Learning", nil)
		t.no(string.find(line("Ben"), "right"), line("Ben"))
		talk(ben, "bought", false); talk(ben, "sent", true); talk(ben, "cheap", true); fire("called", ben, true, {}, "daily") -- four right ones
		talk(ben, "bought", true); talk(ben, "offended", false); fire("called", ben, false, {}, "lot") -- three wrong ones
		t.ok(string.find(line("Ben"), "right: 4 of the first 7, 4 of the last 7, 4 of all 7", 1, true), line("Ben"))
	end)
	t.test("the first ten and the last ten: does he get better?", function()
		local cat = come("Cat")
		for i = 1, 10 do talk(cat, "bought", i % 2 == 0) end -- 5 of 10
		for i = 1, 13 do talk(cat, i <= 4 and "offended" or "sent", i > 4) end -- 9 of the last 10
		t.ok(string.find(line("Cat"), "right: 5 of the first 10, 9 of the last 10, 14 of all 23", 1, true), line("Cat"))
	end)

	t.test("an auction: how many fakes of players came, and how many were believed. Everybody gets a line, then it is quiet", function()
		local dan, real, fake = come("Dan"), {}, { fake = { tier = "Good" } }; heard()
		fire("phase", "Shop", 0, 4); fire("phase", "Bell", 0, 4); fire("phase", "Auction", 0, 4)
		fire("stage", dan, fake, true); fire("stage", dan, fake, false); fire("stage", dan, real, true)
		fire("called", dan, true, real, "lot"); fire("called", dan, true, fake, "special"); fire("called", dan, false, real, "lot"); fire("called", dan, true, real, "daily"); t.equal(heard(), {})
		fire("phase", "Results", 0, 4); local out = heard(); t.equal(#out, 5)
		t.equal(out[1], "TEST DAY  Dan: here 0:00 | his last step: joined | right: 3 of the first 4, 3 of the last 4, 3 of all 4 | own fakes: 2 shown, 1 sold")
		t.equal(out[5], "TEST DAY  auction of day 4: 2 fakes of players shown, 1 sold | 2 of 3 calls were right")
		fire("phase", "Shop", 0, 5); fire("phase", "Results", 0, 5); t.equal(heard(), {}, "nobody was at an auction")
	end)
	t.test("he leaves: one line. He comes again: it goes on, and nobody counts the time between", function()
		local eva = come("Eva"); heard(); now += 60; fire("leaving", eva); t.equal(heard(), { "TEST DAY  Eva: gone after 1:00 | his last step: joined" })
		fire("leaving", eva); t.equal(heard(), {}, "nobody leaves twice"); now += 3600; fire("step1", eva, "joined"); fire("ready", eva, {}); step(eva, "ready", 3); step(eva, "robot", 20)
		t.equal(line("Eva"), "Eva: here 1:23 | robot 0:20 | slowest step: robot 0:20 | his last step: robot")
	end)
	t.test("a long day with many people: it stays small", function()
		for i = 1, 60 do local p = come("P" .. i); talk(p, "sent", true); if i % 10 ~= 0 then fire("leaving", p) end end
		heard(); t.equal(#Notes.lines(), 12); t.equal(string.match(Notes.lines()[1], "^%w+"), "P60")
		t.ok(line("Ann") and line("Dan"), "whoever is here is never forgotten"); t.no(line("P1"))
	end)

	t.test("a whole server for two days: the numbers fit to what they have done", function()
		local w = World.new(t, { seed = 5 })
		function Notes.time() return w.now end
		heard()
		local ann, ben = w:add("Ada", World.SHARP), w:add("Bob", World.GUESS)
		local rng = Random.new(3)
		for _, me in { ann, ben } do -- something for the stage: two fakes for each
			for _, id in { "boltbot", "rubaduck" } do local x = w.m.Forge.make(rng, { id = id, fake = true, tier = "Good" }); x.from, x.paid, x.state = "customer", 10, "fake"; w.m.Stock.add(me.player, x) end
		end
		local mine, shown, lots = { Ada = { 0, 0 }, Bob = { 0, 0 } }, { 0, 0 }, 0
		local function count(p, is) local q = mine[p.Name]; q[1] += is and 1 or 0; q[2] += 1 end
		local stops = {
			Bus.on("called", function(p, is) count(p, is) end),
			Bus.on("over", function(p, deal) local how = deal.over.how; if how == "bought" or how == "sent" or how == "cheap" or how == "offended" then count(p, how ~= "offended" and (how ~= "bought" or not deal.item.fake)) end end),
			Bus.on("stage", function(_, item, sold) lots += 1; if item.fake then shown[1] += 1; shown[2] += sold and 1 or 0 end end),
		}
		w:run(740)
		for _, stop in stops do stop() end
		local days, fakes, sold = 0, 0, 0
		for _, text in heard() do
			t.log(text)
			local a, b = string.match(text, "auction of day %d+: (%d+) fakes? of players shown, (%d+) sold")
			if a then days += 1; fakes += tonumber(a) :: number; sold += tonumber(b) :: number end
		end
		t.ok(days >= 1, "no auction in two days"); t.equal({ fakes, sold }, shown); t.ok(lots > 0, "nobody has sent anything")
		for name, q in mine do
			t.ok(q[2] > 5, name .. " sleeps"); t.ok(string.find(line(name), string.format("%d of all %d", q[1], q[2]), 1, true), name .. " " .. q[1] .. " of " .. q[2] .. ": " .. line(name))
		end
		t.ok(string.find(line("Ada"), "here 1[12]:%d%d"), line("Ada"))
		w:leave(ann); w:leave(ben); t.equal(#heard(), 2)
	end)
end
