-- Store: nothing gets lost, nothing old overwrites something new, and the memory of the tests is as strict as Roblox
local Http = game:GetService("HttpService")
local Server = game:GetService("ServerScriptService").Game
return function(t)
	local Store = require(Server.Store)

	-- every request stops here until the test lets the first one go on: go(held) or go(held, "no answer", true)
	local function hold()
		local held = {}
		Store.trouble = function(what, key)
			table.insert(held, { what = what, key = key, thread = coroutine.running() })
			return coroutine.yield()
		end
		return held
	end
	local function go(held, text, written) task.spawn(table.remove(held, 1).thread, text, written) end
	local function add(old) return (old or 0) + 1 end

	t.test("memory in Edit", function() t.equal(Store.real, false) end)

	t.test("a value comes back exactly as it was saved, and is a copy", function()
		Store.memory()
		local s = Store.open("A_v1")
		local function good()
			return { zero = 0, big = 1e12, bigger = 2 ^ 53, part = 0.1, third = 1 / 3, less = -5, yes = true, no = false, text = "h\u{e9}llo \u{2603} \"x\" \\ \n </b>", none = "", empty = {},
				list = { 1, 2, 3 }, deep = { a = { b = { c = { { id = "x" }, { id = "y" } } } } }, ["101"] = "a number as text is fine", [""] = 1 }
		end
		local mine = good()
		local ok, answer = s:update("k", function(old) t.equal(old, nil); return mine end)
		t.ok(ok); t.equal(answer, good()); t.ok(answer ~= mine and answer.list ~= mine.list, "the same table, not a copy")
		answer.zero, mine.list[1] = 5, 99
		local _, read = s:read("k")
		t.equal(read, good())
		read.deep.a = nil
		t.equal({ s:read("k") }, { true, good() })
		for _, v in { 5, 0, "word", true, false, {}, { 1 } } do t.equal({ s:update("one", function() return v end) }, { true, v }); t.equal({ s:read("one") }, { true, v }) end
	end)

	t.test("nil leaves it, and the answer is what stands there", function()
		Store.memory()
		local s = Store.open("A_v1")
		t.equal({ s:update("k", function() return nil end) }, { true })
		t.equal({ s:read("k") }, { true })
		s:update("k", function() return { n = 1 } end)
		t.equal({ s:update("k", function() return nil end) }, { true, { n = 1 } })
		t.equal({ Store.open("A_v1"):read("k") }, { true, { n = 1 } }, "the same store opened twice")
		t.equal({ Store.open("B_v1"):read("k") }, { true }, "another store")
	end)

	t.test("5 tries, then no answer and nothing is written", function()
		Store.memory()
		local s, asked = Store.open("A_v1"), {}
		Store.trouble = function(what, key) table.insert(asked, what .. " " .. key); return "no answer" end
		t.equal({ s:update("k", add) }, { false, "no answer" })
		t.equal(asked, { "update k", "update k", "update k", "update k", "update k" })
		t.equal({ s:read("k") }, { false, "no answer" }); t.equal(#asked, 6, "read tries once")
		Store.trouble = nil
		t.equal({ s:read("k") }, { true })
		local n = 0
		Store.trouble = function() n += 1; return n < 5 and "no answer" or nil end
		t.equal({ s:update("k", add) }, { true, 1 }, "the fifth try works")
	end)

	t.test("written, but the answer got lost", function()
		Store.memory()
		local s, n = Store.open("A_v1"), 0
		Store.trouble = function() n += 1; return n <= 2 and "lost" or nil, true end
		t.equal({ s:update("k", add) }, { true, 3 }, "two lost ones count as well")
		Store.trouble = function() return "lost", true end
		t.equal({ s:update("k", add) }, { false, "lost" })
		Store.trouble = nil
		t.equal({ s:read("k") }, { true, 8 }, "no answer does not mean that it was not written")
		t.equal({ s:update("k", function(old) return old end) }, { true, 8 }, "asking again tells the truth")
	end)

	t.test("one after another for one key, different keys at the same time", function()
		Store.memory()
		local s, held, done = Store.open("A_v1"), hold(), {}
		for i = 1, 3 do
			task.spawn(function()
				local ok = s:update("a", function(old) old = old or {}; table.insert(old, i); return old end)
				table.insert(done, { i, ok })
			end)
		end
		task.spawn(s.update, s, "b", add)
		task.spawn(Store.open("B_v1").update, Store.open("B_v1"), "a", add)
		local function keys() local out = {}; for i, q in held do out[i] = q.key end return out end
		t.equal(keys(), { "a", "b", "a" }, "the first of every line")
		go(held, "no answer"); go(held); go(held)
		t.equal(keys(), { "a" }, "the first one tries again, nobody passes him")
		for _ = 1, 4 do go(held, "no answer") end
		t.equal(done, { { 1, false } }); t.equal(keys(), { "a" }, "after the fifth try it is the turn of the second")
		go(held); go(held)
		t.equal(done, { { 1, false }, { 2, true }, { 3, true } }); t.equal(#held, 0)
		Store.trouble = nil
		t.equal({ s:read("a") }, { true, { 2, 3 } })
	end)

	t.test("60 at the same moment: none is lost", function()
		Store.memory()
		local s, held = Store.open("A_v1"), hold()
		for _ = 1, 60 do task.spawn(s.update, s, "n", add) end
		t.equal(#held, 1)
		Store.trouble = nil
		go(held)
		t.equal({ s:read("n") }, { true, 60 }); t.ok(Store.flush(0))
	end)

	t.test("the function is called several times and always gets a fresh copy", function()
		Store.memory()
		local s, calls = Store.open("A_v1"), 0
		s:update("k", function() return { n = 1 } end)
		local ok, v = s:update("k", function(old) calls += 1; t.equal(old, { n = 1 }); old.n += 1; return old end)
		t.ok(ok); t.equal(v, { n = 2 }); t.ok(calls > 1)
	end)

	t.test("a function that waits or has a mistake stops the test, and the line goes on", function()
		Store.memory()
		local s = Store.open("A_v1")
		for name, fn in { waits = function() task.wait(); return 1 end, breaks = function(old) return old.x.y end } do
			local ok, why = pcall(s.update, s, "k", fn)
			t.no(ok, name); t.ok(#tostring(why) > 10, name)
			t.ok(Store.flush(0), name)
			t.equal({ s:read("k") }, { true }, name)
		end
		t.equal({ s:update("k", add) }, { true, 1 })
	end)

	t.test("what Roblox refuses stops the test and says where it is", function()
		Store.memory()
		local s = Store.open("A_v1")
		local circle, hole = {}, { 1, 2, 3 }
		circle.me = circle
		hole[2] = nil
		local bad = {
			mixed = { 1, 2, x = 3 }, hole = hole, late = { nil, 2 }, five = { [5] = "x" }, zero = { [0] = "x" }, half = { "x", [1.5] = "y" }, yes = { [true] = 1 }, thing = { [workspace] = 1 },
			nan = 0 / 0, huge = math.huge, less = -math.huge, fn = function() end, vector = Vector3.one, instance = workspace, enum = Enum.Material.Wood, thread = coroutine.create(function() end),
			letters = "\255", key = { ["\255"] = 1 }, circle = circle,
		}
		for name, v in bad do
			for _, lost in { false, true } do
				Store.trouble = lost and function() return "lost", true end or nil
				local ok, why = pcall(s.update, s, "bad", function() return { some = { place = v } } end)
				t.no(ok, name); t.ok(string.find(tostring(why), "bad.some.place", 1, true), name .. ": " .. tostring(why))
				t.no((pcall(s.update, s, "bad", function() return v end)), name .. " alone")
			end
			Store.trouble = nil
			t.equal({ s:read("bad") }, { true }, name .. " was written")
		end
		t.ok(Store.flush(0))
	end)

	t.test("names and keys have 1 to 50 letters", function()
		Store.memory()
		local s, o, fifty = Store.open("A_v1"), Store.ordered("A_v1"), string.rep("k", 50)
		t.equal({ s:update(fifty, add) }, { true, 1 }); t.equal({ s:read(fifty) }, { true, 1 }); t.ok(o:set(fifty, 1))
		for _, key in { "", fifty .. "k", 5, false, {} } do
			t.throws(function() s:update(key, add) end); t.throws(function() s:read(key) end); t.throws(function() o:set(key, 1) end)
		end
		t.throws(function() s:update(nil, add) end)
		for _, name in { "", fifty .. "k", 5 } do t.throws(function() Store.open(name) end); t.throws(function() Store.ordered(name) end) end
	end)

	t.test("the boards", function()
		Store.memory()
		local o = Store.ordered("Eyes_v1")
		t.equal({ o:top(8) }, { true, {} })
		for key, n in { a = 5, b = 1e12, c = 0, d = 7, e = -2 } do t.ok(o:set(key, n)) end
		t.equal({ o:top(3) }, { true, { { "b", 1e12 }, { "d", 7 }, { "a", 5 } } })
		o:set("b", 6)
		t.equal({ o:top(100) }, { true, { { "d", 7 }, { "b", 6 }, { "a", 5 }, { "c", 0 }, { "e", -2 } } })
		t.equal({ Store.open("Eyes_v1"):read("a") }, { true }, "a board is not a store of the same name")
		for _, n in { 1.5, 0 / 0, math.huge, "5", false } do t.throws(function() o:set("a", n) end) end
		for _, n in { 0, 101, 1.5 } do t.throws(function() o:top(n) end) end
		local asked = 0
		Store.trouble = function() asked += 1; return "no answer" end
		t.no((o:set("a", 1))); t.no((o:top(3))); t.equal(asked, 2, "one try each")
	end)

	t.test("flush waits for everything, but not for ever", function()
		Store.memory()
		t.ok(Store.flush(0), "nothing to do")
		local s, held, done = Store.open("A_v1"), hold(), nil
		for i = 1, 8 do task.spawn(s.update, s, "k" .. i, add) end
		task.spawn(s.update, s, "k1", add)
		t.no(Store.flush(0)); t.no(Store.flush(0.05), "the time is over")
		task.spawn(function() done = Store.flush(5) end)
		while #held > 0 do t.equal(done, nil); go(held) end
		task.wait(0.1)
		t.equal(done, true)
	end)
	t.test("flush waits for somebody who got no answer and will ask again", function()
		Store.memory()
		local s = Store.open("A_v1")
		Store.trouble = function() return "no answer" end
		t.no((s:update("k", add)))
		t.no(Store.flush(0.05))
		Store.trouble = nil
		local done
		task.spawn(function() done = Store.flush(5) end)
		task.wait(0.05)
		t.equal(done, nil)
		t.ok((s:update("k", add)))
		task.wait(0.1)
		t.equal(done, true)
	end)

	t.test("memory() starts empty and without trouble", function()
		Store.memory()
		local s = Store.open("A_v1")
		s:update("k", add); Store.ordered("A_v1"):set("k", 1)
		Store.trouble = function() return "no answer" end
		s:update("k", add)
		Store.memory()
		t.equal(Store.trouble, nil); t.ok(Store.flush(0))
		t.equal({ s:read("k") }, { true }); t.equal({ Store.ordered("A_v1"):top(5) }, { true, {} })
	end)

	---------------------------------------------------------------- the half that talks to Roblox: the same file runs in a game whose data stores are made of tables
	local text = Http:GetAsync("http://localhost:8766/Studio/Game/Server/Store.luau", true)
	local function copy(v) if type(v) ~= "table" then return v end local out = {}; for k, x in v do out[k] = copy(x) end return out end
	local function server(studio, running, save)
		local w = { pauses = {}, saved = {}, ids = {}, warned = 0, requests = 0 } -- saved["Players_v1"][key]
		local function open(name)
			if w.closed then error("You must publish this place to the web to access DataStore.") end
			w.saved[name] = w.saved[name] or {}
			return w.saved[name]
		end
		local function request() w.requests += 1; if w.fail and w.fail(w.requests) then error("502: API Services rejected request") end end
		local services = {
			RunService = { IsStudio = function() return studio end, IsRunning = function() return running end },
			HttpService = Http, ReplicatedStorage = { Game = { Config = "Config" } },
			DataStoreService = {
				GetDataStore = function(_, name)
					local d = open(name)
					return {
						UpdateAsync = function(_, key, fn)
							request()
							local new, ids = fn(copy(d[key]), {})
							if w.faster then d[key], w.faster = w.faster, nil; new, ids = fn(copy(d[key]), {}) end -- another server was faster
							if new == nil then return nil end
							d[key], w.ids[key] = copy(new), ids
							return copy(new), "info"
						end,
						GetAsync = function(_, key, options) request(); assert(options.UseCache == false, "from the cache"); return copy(d[key]), "info" end,
					}
				end,
				GetOrderedDataStore = function(_, name)
					local d = open("ordered " .. name)
					return {
						SetAsync = function(_, key, n, more) request(); assert(more == nil); d[key] = n end,
						GetSortedAsync = function(_, up, count)
							request()
							local list = {}
							for key, n in d do table.insert(list, { key = key, value = n }) end
							table.sort(list, function(a, b) return if up then a.value < b.value else a.value > b.value end)
							return { GetCurrentPage = function() return table.move(list, 1, math.min(count, #list), 1, {}) end }
						end,
					}
				end,
			},
		}
		local fn = assert(loadstring("local game, task, require, warn = ...; " .. text, "Store"))
		w.Store = fn({ GetService = function(_, name) return assert(services[name], name) end }, { wait = function(s) table.insert(w.pauses, s) end, spawn = task.spawn },
			function() return { SAVE = { studio = save } } end, function() w.warned += 1 end)
		return w
	end

	t.test("where it really saves", function()
		for _, q in { { false, true, false, true }, { false, true, true, true }, { true, true, false, false }, { true, true, true, true }, { true, false, true, false }, { true, false, false, false } } do
			t.equal(server(q[1], q[2], q[3]).Store.real, q[4], (q[1] and "Studio" or "server") .. (q[2] and " playing" or " Edit") .. (q[3] and " with studio = true" or ""))
		end
		local live, try = server(false, true, false), server(true, true, true)
		for _, w in { live, try } do w.Store.open("Players_v1"):update("User_5", add, { 5 }); w.Store.ordered("Eyes_v1"):set("User_5", 3) end
		t.equal(live.saved, { Players_v1 = { User_5 = 1 }, ["ordered Eyes_v1"] = { User_5 = 3 } })
		t.equal(try.saved, { Test_Players_v1 = { User_5 = 1 }, ["ordered Test_Eyes_v1"] = { User_5 = 3 } }, "Studio never touches the players")
	end)
	t.test("real requests", function()
		local w = server(false, true, false)
		local s = w.Store.open("Players_v1")
		t.equal({ s:update("User_5", function(old) t.equal(old, nil); return { n = 1 } end, { 5 }) }, { true, { n = 1 } })
		t.equal(w.ids.User_5, { 5 }, "Roblox knows whose it is")
		t.equal({ s:update("User_5", function() return nil end, { 5 }) }, { true, { n = 1 } }, "Roblox answers nil, we still know what stands there")
		t.equal({ s:update("User_6", function() return nil end) }, { true })
		t.equal({ s:read("User_5") }, { true, { n = 1 } }); t.equal({ s:read("User_6") }, { true })
		w.faster = { n = 10 }
		t.equal({ s:update("User_5", function(old) old.n += 1; return old end, { 5 }) }, { true, { n = 11 } })
		w.faster = { n = 50 }
		t.equal({ s:update("User_5", function(old) if old.n > 20 then return nil end old.n += 1; return old end, { 5 }) }, { true, { n = 50 } }, "the last call counts")
		local o = w.Store.ordered("Eyes_v1")
		for key, n in { a = 5, b = 9, c = 7 } do t.ok(o:set(key, n)) end
		t.equal({ o:top(2) }, { true, { { "b", 9 }, { "c", 7 } } })
		t.equal(w.pauses, {})
	end)
	t.test("real requests without an answer", function()
		local w = server(false, true, false)
		local s = w.Store.open("Players_v1")
		w.fail = function() return true end
		local ok, why = s:update("User_5", add, { 5 })
		t.no(ok); t.ok(string.find(why, "502", 1, true), why)
		t.equal(w.requests, 5); t.equal(w.pauses, { 1, 2, 4, 8 }); t.equal(w.warned, 1); t.equal(w.Store.real, true, "it never falls back to memory")
		t.no((s:read("User_5"))); t.no((w.Store.ordered("Eyes_v1"):set("a", 1))); t.no((w.Store.ordered("Eyes_v1"):top(5)))
		t.equal(w.requests, 8, "one try each")
		w.fail = function(n) return n < 11 end
		t.equal({ s:update("User_5", add, { 5 }) }, { true, 1 })
		t.equal(w.pauses, { 1, 2, 4, 8, 1, 2 })
		w.closed = true
		t.no((s:update("User_5", add, { 5 }))); t.no((s:read("User_5")))
	end)
end
