--[[
	The wire between server and device (Shared/Net). A real RemoteEvent only works in a running game, so two copies of the module talk to each other here over a made-up one.
	It keeps the order like the real one, and it is as slow and as uneven as a bad mobile network.
]]
local Game = game:GetService("ReplicatedStorage").Game
return function(t)
	local text = t.text(Game.Net)
	local rng, lag, broken = Random.new(4), 0.03, false -- lag: at most so many seconds in one direction. broken: nothing arrives at the server
	local ann, trouble, down = { Parent = true, UserId = 1 }, {}, 0 -- down: so many messages have gone to her
	local server, device = {}, {} -- who listens

	local function track() -- one direction. Nothing overtakes what was sent before it
		local list, runs = {}, false
		return function(hears, ...)
			table.insert(list, { os.clock() + rng:NextNumber() * lag, hears, table.pack(...) })
			if runs then return end
			runs = true
			task.spawn(function()
				while list[1] do
					local q = table.remove(list, 1)
					while os.clock() < q[1] do task.wait() end
					for _, fn in q[2] do
						task.spawn(function(...)
							local ok, why = pcall(fn, ...)
							if not ok then table.insert(trouble, why) end
						end, table.unpack(q[3], 1, q[3].n))
					end
				end
				runs = false
			end)
		end
	end
	local there, back = track(), track()
	local event = { OnServerEvent = { Connect = function(_, fn) table.insert(server, fn) end }, OnClientEvent = { Connect = function(_, fn) table.insert(device, fn) end } }
	function event:FireServer(...) if not broken then there(server, ann, ...) end end
	function event:FireClient(who, ...) assert(who == ann and who.Parent, "to somebody who has left"); down += 1; back(device, ...) end
	local services = {
		ReplicatedStorage = { WaitForChild = function() return { WaitForChild = function(_, name) assert(name == "Event", name); return event end } end },
		RunService = { IsClient = function() return true end, IsRunning = function() return true end },
		Players = { PlayerRemoving = { Connect = function() end } },
	}
	local function copy()
		local fn, why = loadstring("local game, Instance = ...; " .. text, "Net")
		assert(fn, why)
		return fn({ GetService = function(_, name) return services[name] end }, { new = function(class) return class == "RemoteEvent" and event or {} end })
	end
	local S, D = copy(), copy()
	S.handle("step", { n = "int" }, function(player, q) S.send(player, "count", { n = q.n }); return true, { n = q.n } end)
	S.handle("slow", { n = "int" }, function(_, q) task.wait((10 - q.n) * 0.03); return true, q.n end)
	S.handle("yes", {}, function() return true end)
	S.handle("no", {}, function() return false, "Not now, please!" end)
	S.start()
	local seen = 0
	D.on("count", function(v) seen = v.n end)
	local function all(n, fn) -- n questions in the same moment -> the answers
		local got, open = {}, n
		for i = 1, n do task.spawn(function() got[i] = { fn(i) }; open -= 1 end) end
		local till = os.clock() + 5
		while open > 0 and os.clock() < till do task.wait() end
		t.equal(open, 0, "somebody still waits for his answer")
		return got
	end

	t.test("what the server has sent before an answer is there before the answer", function()
		for i = 1, 20 do
			local ok, answer = D.ask("step", { n = i })
			t.equal({ ok, answer.n, seen }, { true, i, i })
		end
	end)
	t.test("ten questions at once, the last one is answered first: everybody gets his own answer", function()
		task.wait(1)
		for i, q in all(10, function(i) return D.ask("slow", { n = i }) end) do t.equal(q, { true, i }) end
	end)
	t.test("yes without a word, no with a reason, unknown and wrong questions", function()
		task.wait(1)
		t.equal({ D.ask("yes") }, { true }); t.equal({ D.ask("no") }, { false, "Not now, please!" })
		t.equal({ D.ask("what") }, { false, "unknown" }); t.equal({ D.ask("step", { n = "a" }) }, { false, "bad data" }); t.equal({ D.ask("step") }, { false, "bad data" })
	end)
	t.test("whoever only tells something gets no answer", function()
		task.wait(0.2)
		local before = down
		D.tell("yes"); D.tell("no"); D.tell("what"); task.wait(0.3)
		t.equal(down, before)
	end)
	t.test("two wishes arrive in the order in which they were made, also when only one of them waits", function()
		task.wait(1)
		for i = 1, 6 do D.tell("step", { n = 100 + i }); local _, answer = D.ask("step", { n = i }); t.equal({ answer.n, seen }, { i, i }) end
	end)
	t.test("no answer: after some time it is given up. A late answer disturbs nobody", function()
		task.wait(1)
		D.patience, broken = 0.2, true
		local t0 = os.clock()
		t.equal({ D.ask("step", { n = 1 }) }, { false, "offline" }); t.ok(os.clock() - t0 >= 0.19, "too early")
		broken, D.patience = false, 0.05
		t.equal({ D.ask("slow", { n = 1 }) }, { false, "offline" }, "the answer needs 0.27 seconds")
		t.equal({ D.ask("slow", { n = 7 }, 5) }, { true, 7 }, "the very first question of all waits longer: what happened while he was away is told only once"); task.wait(0.4)
		D.patience = 5
		t.equal({ D.ask("slow", { n = 8 }) }, { true, 8 }); task.wait(0.4)
		D.patience = 30
	end)
	t.test("the window that has asked is gone before the answer comes", function()
		local thread = task.spawn(function() D.ask("slow", { n = 5 }) end)
		task.cancel(thread); task.wait(0.4)
		t.equal(trouble, {})
	end)
	t.test("a tool that runs beside the game has its own copy: nobody takes the answers of the other one", function()
		task.wait(1)
		local E = copy()
		for i, q in all(10, function(i) return (i % 2 == 0 and D or E).ask("slow", { n = i }) end) do t.equal(q, { true, i }) end
	end)
	t.test("too many questions: every one is answered, and some with a no", function()
		task.wait(2)
		local yes, no = 0, 0
		for _, q in all(40, function() return D.ask("yes") end) do
			if q[1] then yes += 1 else no += 1; t.equal(q[2], "Not so fast!") end
		end
		t.ok(yes >= 24 and no >= 10, yes .. " yes, " .. no .. " no")
	end)
	t.test("made-up numbers of a cheater, and somebody who leaves while the server thinks", function()
		task.wait(2)
		for _, id in { "a", {}, true, 0 / 0, math.huge, -1 } do event:FireServer("step", { n = 7 }, id) end
		task.wait(0.4); t.equal(seen, 7); t.equal({ D.ask("yes") }, { true })
		event:FireServer("slow", { n = 5 }, 3); task.wait(0.06); ann.Parent = nil; task.wait(0.4)
		t.equal(trouble, {})
	end)
end
