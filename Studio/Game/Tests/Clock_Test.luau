-- tests of Server/Clock: the phases of the market day, their times, the attributes of workspace, and what Auction, Tutorial and Door do with it
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game

return function(t)
	local Config, Rules = require(Game.Config), require(Game.Rules)
	local Bus, Clock, AuctionRun = require(Server.Bus), require(Server.Clock), require(Server.AuctionRun)
	local DAY, NOW = Config.DAY, 1766600000.35 -- server time is a big number
	t.test("one whole day is as long as all its parts: the hands of the big clock go by this number", function()
		local LOT = Config.LOT
		t.equal(DAY.LENGTH, DAY.SHOP + DAY.BELL + LOT.COUNT * (LOT.INSPECT + LOT.BID + LOT.REVEAL) + DAY.RESULTS)
	end)
	local ORDER = { "Shop", "Bell", "Auction", "Results" }
	local LOOKS = { Shop = "Day", Bell = "Bell", Auction = "Night", Results = "Night" }
	local ALONE = 60 -- so long an auction takes when nobody holds one
	local now, heard = NOW, {}

	local function read() -- all attributes
		local out = {}
		for _, k in { "Phase", "PhaseEnds", "Day", "DayLength", "NextAuction", "Look", "Waits" } do out[k] = workspace:GetAttribute(k) end
		return out
	end
	Bus.on("phase", function(phase, ends, day) table.insert(heard, { phase = phase, ends = ends, day = day, at = now, seen = read(), clock = { Clock.phase, Clock.ends, Clock.day } }) end)
	local function begin() -- the first day of a new server
		Clock.busy, Clock.still, Clock.day = nil, nil, 1
		heard = {}
		Clock.start(now)
	end
	local function step(seconds) now += seconds or 0.2; Clock.step(now) end
	local function run(seconds) for _ = 1, math.round(seconds * 5) do step() end end
	local function to(phase)
		local steps = 0
		while Clock.phase ~= phase do step(); steps += 1; t.ok(steps < 5000, phase .. " never comes") end
	end
	local function order() local out = {}; for i, q in heard do out[i] = q.phase .. q.day end return table.concat(out, " ") end

	t.test("150 seconds Shop, 15 seconds Bell, the auction, 15 seconds Results, then the next day", function()
		begin()
		t.equal(#heard, 1, "everybody hears of the first phase when the clock starts")
		run(2 * (DAY.SHOP + DAY.BELL + ALONE + DAY.RESULTS) + 5)
		t.equal(order(), "Shop1 Bell1 Auction1 Results1 Shop2 Bell2 Auction2 Results2 Shop3")
		local long = { Shop = DAY.SHOP, Bell = DAY.BELL, Auction = ALONE, Results = DAY.RESULTS }
		for i, q in heard do
			t.near(q.ends - q.at, long[q.phase], 1e-6)
			if heard[i + 1] then t.near(heard[i + 1].at - q.at, long[q.phase] + 0.1, 0.11, q.phase) end -- ends with the first step after it
		end
	end)
	t.test("the attributes are right before anybody hears of the phase", function()
		begin(); run(DAY.SHOP + DAY.BELL + ALONE + DAY.RESULTS + 1)
		local bell
		for _, q in heard do
			if q.phase == "Shop" then bell = q.ends + DAY.BELL elseif q.phase == "Bell" then bell = q.ends end -- the auction begins when the bell stops
			t.equal(q.clock, { q.phase, q.ends, q.day })
			t.equal(q.seen, { Phase = q.phase, PhaseEnds = q.ends, Day = q.day, DayLength = DAY.LENGTH, NextAuction = bell, Look = LOOKS[q.phase] })
		end
		t.equal(#heard, 5)
	end)
	t.test("NextAuction is the moment when the auction really begins", function()
		begin(); to("Bell"); local said = read().NextAuction
		to("Auction"); t.ok(now >= said and now < said + 0.21); t.equal(read().NextAuction, said, "the big clock goes on from there")
		to("Results"); t.equal(read().NextAuction, said); to("Shop"); t.near(read().NextAuction, now + DAY.SHOP + DAY.BELL)
	end)

	t.test("the auction takes as long as it is busy", function()
		local busy = true
		begin(); Clock.busy = function() return busy end
		to("Auction"); t.near(Clock.ends, now + DAY.LENGTH - DAY.SHOP - DAY.BELL - DAY.RESULTS, 1e-6, "only a guess")
		run(500); t.equal({ Clock.phase, #heard }, { "Auction", 3 })
		busy = false; step(); t.equal(Clock.phase, "Results"); t.near(Clock.ends, now + DAY.RESULTS)
		run(DAY.RESULTS - 0.4); t.equal(Clock.phase, "Results"); run(0.6); t.equal({ Clock.phase, Clock.day }, { "Shop", 2 })
		to("Auction"); step(); t.equal(Clock.phase, "Results", "no auction tonight")
	end)
	t.test("nobody comes to the stage: after 30 seconds the day goes on", function()
		local show
		begin(); Clock.busy = function() return show.stage ~= "over" end
		to("Auction")
		show = AuctionRun.new({ id = "big", of = 5, people = {}, rng = Random.new(1), now = now, finish = function() end, next = function() end, on = function() end })
		local from = now
		while Clock.phase == "Auction" do step(); show:step(now) end
		t.near(now - from, DAY.WAIT + 0.2, 0.21); run(DAY.RESULTS + 0.4); t.equal({ Clock.phase, Clock.day }, { "Shop", 2 })
	end)

	t.test("everybody is learning: the shop time stands still", function()
		for _, after in { 0, 0.2, 33.3, DAY.SHOP - 0.4 } do
			begin(); if after > 0 then run(after) end
			local learning = true
			Clock.still = function() return learning end
			local left = Clock.ends - now
			step()
			local stands = Clock.ends - now
			t.ok(stands >= left - 0.2 and stands < left + 1.6, "never shorter, hardly longer: " .. left .. " -> " .. stands)
			local sign = Rules.clock(read().NextAuction - now)
			for i = 1, 1500 do
				step(i % 100 == 0 and 30 or 0.2)
				t.near(Clock.ends - now, stands); t.equal({ Clock.phase, read().PhaseEnds, read().NextAuction }, { "Shop", Clock.ends, Clock.ends + DAY.BELL })
				for _, late in { -0.05, 0, 0.1, 0.3 } do t.equal(Rules.clock(read().NextAuction - now - late), sign, "the time on the signs does not jump to and fro") end
			end
			t.equal(#heard, 1); t.equal(read().Waits, true, "the signs say SOON!")
			learning = false; step(); t.equal(read().Waits, nil, "at once they show the time again"); run(stands - 0.6); t.equal(Clock.phase, "Shop"); run(0.8); t.equal(Clock.phase, "Bell", "it goes on where it stood")
			learning = true; run(DAY.BELL + 0.4); t.equal(Clock.phase, "Auction", "only the shop time stands still"); run(ALONE + DAY.RESULTS + 1); t.equal({ Clock.phase, Clock.day }, { "Shop", 2 })
		end
	end)
	t.test("learning, not learning, learning ...: the shop time never gets shorter than without", function()
		for seed = 1, 20 do
			begin()
			local rng, learning, gone, stops = Random.new(seed), false, 0, 0
			Clock.still = function() return learning end
			while Clock.phase == "Shop" do
				learning = stops < 20 and rng:NextNumber() < 0.5 -- not for ever: every stop makes the rest up to 1.5 seconds longer, so the day would never end
				if learning then stops += 1 else gone += 0.2 end
				step()
			end
			t.equal(stops, 20)
			t.ok(gone >= DAY.SHOP - 0.2 and gone < DAY.SHOP + stops * 1.6, gone .. " seconds")
		end
	end)

	t.test("soon: the auction is near. All signs follow in one step, and nobody hears of a new phase", function()
		for _, after in { 0, 0.2, 60, DAY.SHOP - DAY.SOON - 0.3 } do
			begin(); if after > 0 then run(after) end
			Clock.soon(now)
			t.near(Clock.ends, now + DAY.SOON, 1e-6)
			t.equal(read(), { Phase = "Shop", PhaseEnds = Clock.ends, Day = 1, DayLength = DAY.LENGTH, NextAuction = Clock.ends + DAY.BELL, Look = "Day" }, "at once, not with the next step")
			local ends = Clock.ends
			run(10); Clock.soon(now); t.equal({ Clock.ends, read().PhaseEnds }, { ends, ends }, "once more: there is less left already")
			t.equal({ Clock.phase, #heard }, { "Shop", 1 })
			run(DAY.SOON - 10.4); t.equal(Clock.phase, "Shop"); run(0.8); t.equal(Clock.phase, "Bell"); t.near(Clock.ends, now + DAY.BELL, 0.8)
			run(DAY.BELL + ALONE + DAY.RESULTS + 1); t.equal({ Clock.phase, Clock.day }, { "Shop", 2 }); t.near(Clock.ends - heard[#heard].at, DAY.SHOP, 1e-6, "the next day has its full time")
		end
	end)
	t.test("soon: never longer, and only in the shop time", function()
		begin(); run(DAY.SHOP - DAY.SOON + 0.4)
		local function same(text) local before, ends = read(), Clock.ends; Clock.soon(now); t.equal(read(), before, text); t.equal(Clock.ends, ends, text) end
		same("less is left"); run(40); same("5 seconds are left")
		for _, phase in { "Bell", "Auction", "Results" } do to(phase); same(phase); run(1); same(phase) end
	end)
	t.test("soon after the time has stood still, and while it does", function()
		begin()
		local learning = true
		Clock.still = function() return learning end
		run(100); learning = false
		Clock.soon(now); step(); t.near(Clock.ends - now, DAY.SOON - 0.2, 1e-3, "it runs on from there"); run(DAY.SOON - 0.6); t.equal(Clock.phase, "Shop"); run(0.8); t.equal(Clock.phase, "Bell")
		begin(); Clock.still = function() return learning end; learning = true; run(100)
		Clock.soon(now); run(100); t.near(Clock.ends - now, DAY.SOON, 1.6, "now it stands still there"); t.near(read().NextAuction - now, DAY.SOON + DAY.BELL, 1.6)
	end)

	t.test("skip: the part that runs now ends with the next step, but never an auction", function()
		begin()
		for _, q in { { "Shop", "Bell" }, { "Bell", "Auction" }, { "Auction", "Auction" }, { "Auction", "Auction" } } do
			t.equal(Clock.phase, q[1]); Clock.skip(); Clock.skip(); t.equal(Clock.phase, q[1], "with the next step"); step(); t.equal(Clock.phase, q[2]); step(); t.equal(Clock.phase, q[2], "only this one")
		end
		to("Results"); step(); t.equal(Clock.phase, "Results", "the skip of the auction is forgotten")
		Clock.skip(); step(); t.equal({ Clock.phase, Clock.day }, { "Shop", 2 })
		Clock.still = function() return true end
		run(2); t.equal(read().Waits, true); Clock.skip(); step(); t.equal({ Clock.phase, read().Waits }, { "Bell" }, "also while the time stands still")
		t.near(Clock.ends, now + DAY.BELL); t.near(read().NextAuction, now + DAY.BELL)
	end)
	t.test("a server that sleeps for 30 seconds skips nothing and makes nothing shorter", function()
		begin()
		for i = 2, 60 do
			local phase, ends = Clock.phase, Clock.ends
			while #heard < i do
				step(30)
				t.ok(Clock.phase == phase or now >= ends)
			end
			local q = heard[i]
			t.equal(q.phase, ORDER[(i - 1) % 4 + 1]); t.equal(q.day, (i - 1) // 4 + 1)
			t.near(q.ends - q.at, q.phase == "Shop" and DAY.SHOP or q.phase == "Bell" and DAY.BELL or q.phase == "Auction" and ALONE or DAY.RESULTS)
		end
	end)
	t.equal(Bus.errors, 0)
end
