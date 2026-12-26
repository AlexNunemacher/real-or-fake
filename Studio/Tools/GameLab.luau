--[[
	REAL OR FAKE - the test bench for the game code. Runs in Studio (Edit, local place) and does the jobs that Studio/Tools/lab.sh hands in.
	A job is a text file Studio/Export/lab/<id>.job.txt:   first line = check | run <Test> <seconds> <stand-ins> | install | clean, then all files of Studio/Game.
	check     compiles every file and names the lines with mistakes
	run       runs Studio/Game/Tests/<Test>.luau. The code is NOT put into the place: empty ModuleScripts stand for the files (so script.Parent.X and
	          ReplicatedStorage.Game.X work as in the game), and require gets the text straight from the file. Studio loses memory for every changed script,
	          this way hundreds of tests cost nothing. Every run starts fresh: no module remembers the run before
	install   really puts the code into the place, for playing
	clean     takes the empty ModuleScripts of the tests away again. Always before saving or playing: the game would stumble over them
	The answer comes back as Studio/Export/lab/<id>.out.txt.
	With "@Export/trial/" at the end of the first line the job takes all files of the game from that copy of the folder Studio. So repairs can be tested while others still test the real files.

	SAFETY   In the night of 2026-12-25 Studio took 13.7 GB, and this PC crashed. A loop in Clock_Test never ended and never paused, so the time limit could not stop it.
	It changed attributes of workspace, and listeners that earlier tests had left behind (State.start) put a little job into the queue for every change: 100 MB a second.
	Now every loop of every file a test loads asks the guard first (guarded). It ends the run when the time is over, when a loop does not pause for QUIET seconds
	or when the run takes too much memory, and the answer names the loop. After a run nothing of it can start a job any more (tasks), and a thread that is still
	alive stops at its next loop. When Studio or this PC is full, no test begins at all. Studio/Export/lab/now.txt says what is running.

	Start it in Edit:   local m = Instance.new("ModuleScript"); m.Source = <this file>; task.spawn(require(m).serve)
	While jobs wait:    task.spawn(require(m).serve, <seconds since 1970>): goes on with all jobs that were handed in since then and have no answer yet
	Stop it:            shared.lab = nil
]]
local Http = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local BASE = "http://localhost:8766/Studio/"
local FULL, ROOM = 9000, 600 -- MB: when Studio has taken so much, or when so little of the RAM is free, no test begins any more
local MORE = 700 -- MB: so much may Studio grow while one test runs
local QUIET = 10 -- seconds a loop may run without a pause (t.breathe)
local Lab = {}

local side = "" -- where the files of the running job come from: "" = Studio itself, "Export/trial/" = a copy
local function get(path)
	if side ~= "" and string.sub(path, 1, 5) == "Game/" then path = side .. path end
	local ok, r = pcall(Http.GetAsync, Http, BASE .. path, true)
	if ok then return r end
	return nil, r
end
local function post(name, text) pcall(Http.PostAsync, Http, BASE .. "Export/lab/" .. name, text == "" and " " or text, Enum.HttpContentType.TextPlain) end

local HOMES = {
	Shared = function() return game:GetService("ReplicatedStorage"), "Game" end,
	Server = function() return game:GetService("ServerScriptService"), "Game" end,
	Client = function() return game:GetService("StarterPlayer").StarterPlayerScripts, "Game" end,
	Tests = function() return game:GetService("ServerStorage"), "GameTests" end,
}

-- files = { "Game/Shared/Config.luau", ... }. Puts all of them into the place. Returns the number and a list of problems
function Lab.install(files, withTests)
	local folders, bad, n = {}, {}, 0
	local texts = {}
	for _, path in files do
		if withTests or not string.find(path, "/Tests/") then
			local text, why = get(path)
			if text then table.insert(texts, { path, text }) else table.insert(bad, path .. ": not readable (" .. tostring(why) .. ")") end
		end
	end
	for kind, home in HOMES do
		local parent, name = home()
		local old = parent:FindFirstChild(name)
		if old then old:Destroy() end
		if kind ~= "Tests" or withTests then
			local f = Instance.new("Folder")
			f.Name = name
			folders[kind] = f
		end
	end
	for _, q in texts do
		local kind, name = string.match(q[1], "^Game/(%a+)/(.+)%.luau$")
		if kind and folders[kind] then
			local class = "ModuleScript"
			if string.sub(name, -7) == ".server" then class, name = "Script", string.sub(name, 1, -8)
			elseif string.sub(name, -7) == ".client" then class, name = "LocalScript", string.sub(name, 1, -8) end
			local s = Instance.new(class)
			s.Name = name
			s.Source = q[2]
			s.Parent = folders[kind]
			n += 1
		end
	end
	for kind, f in folders do
		local parent = HOMES[kind]()
		f.Parent = parent
	end
	return n, bad
end

-- empty ModuleScripts for all files. Returns { [instance] = path }
-- A server module that does not exist yet is replaced by Tests/Stand/<name>.luau. want = "Stock,Models": use the stand-ins of these also when the real ones are there.
-- A test that always needs some says so in its first lines:   -- Stand-ins: Stock,Models
local function tree(files, want)
	local map, there = {}, {}
	local function put(kind, name, path)
		local parent, folder = HOMES[kind]()
		local f = parent:FindFirstChild(folder)
		if not f then f = Instance.new("Folder"); f.Name, f.Parent = folder, parent end
		local m = f:FindFirstChild(name)
		if not m then m = Instance.new("ModuleScript"); m.Name, m.Source, m.Parent = name, "", f end
		map[m] = path
	end
	for _, path in files do
		local kind, name = string.match(path, "^Game/(%a+)/(.+)%.luau$")
		if kind and HOMES[kind] and not string.find(name, "[%./]") then put(kind, name, path); there[kind .. "/" .. name] = true end
	end
	for _, path in files do
		local name = string.match(path, "^Game/Tests/Stand/(%a+)%.luau$")
		if name and (not there["Server/" .. name] or string.find("," .. (want or "") .. ",", "," .. name .. ",", 1, true)) then put("Server", name, path) end
	end
	return map
end
---------------------------------------------------------------- safety
function Lab.memory() return math.floor(game:GetService("Stats"):GetTotalMemoryUsageMb()) end -- MB in the RAM. Quick, but what Windows has moved to the disk is missing
function Lab.pc() -- asks the file server: MB that Studio has really taken, MB of RAM that are free. When it does not know, the second is huge
	local ok, r = pcall(Http.GetAsync, Http, "http://localhost:8766/__memory", true)
	local a, more, b = string.match(ok and r or "", "^(%d+) (%d+) (%d+)")
	return tonumber(a) or Lab.memory(), a and math.min(tonumber(b), tonumber(more)) or math.huge -- more = with the part of the disk that Windows may use
end
local function guard(seconds)
	local g = { began = os.clock(), pause = os.clock(), first = Lab.memory(), over = false, stop = nil }
	local turns, looked, seen, since = 0, g.began, nil, g.began
	function g.turn() -- every loop calls this at the beginning of every turn
		if g.over then coroutine.yield() end -- the run has ended long ago. Nobody wakes this thread up any more, so it is gone
		if g.stop then error(g.stop, 0) end -- also a pcall around the first error does not help it
		turns += 1
		if turns % 50 > 0 then return end
		local t = os.clock()
		if t - looked < 0.1 then return end
		looked = t
		if seen ~= g.pause then seen, since = g.pause, t end -- the first turn after a pause: from here on it is this loop that runs. What stood still before was somebody else's work
		local grown = Lab.memory() - g.first
		if t - g.began > seconds then g.stop = "stopped after " .. seconds .. " seconds, in this loop"
		elseif t - since > QUIET then g.stop = "stopped, because Studio stood still for " .. QUIET .. " seconds. Does this loop ever end? If it does, it needs t.breathe()"
		elseif grown > MORE then g.stop = "stopped because Studio has grown by " .. grown .. " MB, in this loop" end
		if g.stop then error(g.stop, 0) end
	end
	return g
end
local function tasks(g) -- the task library for the tested code. When the run is over nothing new starts: a listener nobody has disconnected would fill the memory
	local own = table.clone(task)
	for _, name in { "spawn", "defer", "delay" } do
		own[name] = function(...)
			if g.over then return nil end
			return task[name](...)
		end
	end
	return own
end
local texts = {} -- [text] = the same text with guards
local function guarded(text) -- "while x do" -> "while x do __turn();". Words in strings and comments stay as they are, and so do the numbers of the lines
	if texts[text] then return texts[text] end
	local out, copied, i = {}, 1, 1
	while true do
		local a = string.find(text, "[%a_%-%[\"'`]", i)
		if not a then break end
		local c, eq = string.sub(text, a, a), nil
		if c == "-" then
			eq = string.match(text, "^%-%-%[(=*)%[", a)
			if not eq then i = string.sub(text, a, a + 1) == "--" and (string.find(text, "\n", a, true) or #text) + 1 or a + 1 end
		elseif c == "[" then
			eq = string.match(text, "^%[(=*)%[", a)
			if not eq then i = a + 1 end
		elseif c == "\"" or c == "'" or c == "`" then
			i = a + 1
			while true do
				local b = string.find(text, "[\\" .. c .. "]", i)
				if not b then i = #text + 1 break end
				if string.sub(text, b, b) == c then i = b + 1 break end
				i = b + 2 -- the sign after a backslash belongs to the string
			end
		else
			local _, b = string.find(text, "^[%w_]+", a)
			local word = string.sub(text, a, b)
			i = b + 1
			if word == "do" or word == "repeat" then
				table.insert(out, string.sub(text, copied, b) .. " __turn();")
				copied = b + 1
			end
		end
		if eq then i = (select(2, string.find(text, "]" .. eq .. "]", a, true)) or #text) + 1 end
	end
	table.insert(out, string.sub(text, copied))
	texts[text] = table.concat(out)
	return texts[text]
end
Lab.guarded = guarded

-- a require that reads the files. Every loader has its own memory
local function loader(map, g)
	local done, busy, own, load = {}, {}, tasks(g), nil
	load = function(m)
		local path = map[m]
		if not path then return require(m) end -- MapBuilder and other real modules
		if done[m] then return done[m][1] end
		if busy[m] then error("circle: " .. path .. " needs itself", 2) end
		busy[m] = true
		local text, why = get(path)
		if not text then error(path .. " is not readable: " .. tostring(why), 2) end
		local fn, err = loadstring("local script, require, __turn, task = ...; " .. guarded(text), (string.gsub(string.gsub(path, "^Game/", ""), "%.luau$", "")))
		if not fn then error(tostring(err), 2) end
		done[m] = { fn(m, load, g.turn, own) }
		busy[m] = nil
		if done[m][1] == nil then error(path .. " returns nothing", 2) end
		return done[m][1]
	end
	return load
end
-- what a test may leave behind
local function sweep()
	local shared = game:GetService("ReplicatedStorage")
	for _, q in { { workspace, "GameTest" }, { workspace, "GameWorld" }, { workspace, "GamePrompts" }, { workspace, "GameFolk" }, { shared, "Live" }, { shared, "GameNet" }, { shared, "ScreenButtons" }, { shared, "Inspect" } } do
		local x = q[1]:FindFirstChild(q[2])
		while x do x:Destroy(); x = q[1]:FindFirstChild(q[2]) end -- there may be more than one
	end
	for _, k in { "Phase", "PhaseEnds", "Day", "DayLength", "NextAuction", "Look", "Waits", "Special", "Reveal", "Drops", "Host", "HostMusic", "HostLights" } do workspace:SetAttribute(k, nil) end -- nothing of a test is saved with the place
end

function Lab.clean() -- what the tests have left in the place itself
	local n = 0
	for kind, home in HOMES do
		local parent, name = home()
		local f = parent:FindFirstChild(name)
		if f and kind == "Tests" then n += #f:GetChildren(); f:Destroy()
		elseif f then
			for _, m in f:GetChildren() do if m:IsA("ModuleScript") and m.Source == "" then n += 1; m:Destroy() end end
			if #f:GetChildren() == 0 then f:Destroy() end
		end
	end
	sweep()
	return n .. " empty scripts taken away"
end

function Lab.check(files)
	local out = {}
	for _, path in files do
		local text, why = get(path)
		if not text then table.insert(out, path .. ": not readable (" .. tostring(why) .. ")")
		else
			local fn, err = loadstring(text, path)
			if not fn then table.insert(out, (string.gsub(tostring(err), "^%[string \"(.-)\"%]", "%1"))) end
		end
	end
	return #out == 0 and "compile: all " .. #files .. " files are fine" or table.concat(out, "\n")
end

-- the little test kit that a test module gets: return function(t) t.test("name", function() t.equal(a, b) end) end
local function show(v, depth)
	if type(v) ~= "table" then return type(v) == "string" and string.format("%q", v) or tostring(v) end
	if (depth or 0) > 3 then return "{...}" end
	local list = {}
	for k, x in v do
		table.insert(list, (type(k) == "number" and "" or tostring(k) .. "=") .. show(x, (depth or 0) + 1))
		if #list > 24 then table.insert(list, "..."); break end
	end
	table.sort(list)
	return "{" .. table.concat(list, ", ") .. "}"
end
local function same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in a do if not same(v, b[k]) then return false end end
	for k in b do if a[k] == nil then return false end end
	return true
end
function Lab.kit(g) -- g = the guard of this run
	local t = { passed = 0, failed = 0, lines = {} }
	local last = os.clock()
	function t.log(...)
		local w = {}
		for _, x in { ... } do table.insert(w, type(x) == "string" and x or show(x)) end
		table.insert(t.lines, table.concat(w, " "))
	end
	function t.breathe() if os.clock() - last > 0.15 then task.wait(); last = os.clock() end end -- call it inside long loops, or Studio stands still
	local function fail(text, note) error((note and note .. ": " or "") .. text, 3) end
	function t.equal(a, b, note) if not same(a, b) then fail("got " .. show(a) .. ", wanted " .. show(b), note) end end
	function t.near(a, b, by, note) if type(a) ~= "number" or not (math.abs(a - b) <= (by or 1e-6)) then fail("got " .. show(a) .. ", wanted about " .. show(b), note) end end
	function t.ok(a, note) if not a then fail("got " .. show(a) .. ", wanted something true", note) end end
	function t.no(a, note) if a then fail("got " .. show(a) .. ", wanted nothing or false", note) end end
	function t.throws(fn, note) if pcall(fn) then fail("wanted an error, but it worked", note) end end
	function t.test(name, fn)
		if g and g.stop then return end
		t.breathe()
		local ok, err = xpcall(fn, function(e) return tostring(e) .. "\n" .. debug.traceback(nil, 2) end)
		if ok then t.passed += 1
		else
			t.failed += 1
			table.insert(t.lines, "FAILED  " .. name .. "\n    " .. string.gsub(tostring(err), "\n", "\n    "))
		end
	end
	return t
end

function Lab.run(files, name, seconds, want)
	local out = {}
	sweep()
	local before = Lab.pc()
	want = (want or "") .. "," .. (string.match(string.sub(get("Game/Tests/" .. name .. ".luau") or "", 1, 600), "%-%- Stand%-ins: ([%a,]+)") or "")
	local map, g = tree(files, want), guard(seconds)
	local load = loader(map, g)
	local m = game:GetService("ServerStorage"):FindFirstChild("GameTests") and game:GetService("ServerStorage").GameTests:FindFirstChild(name)
	if not m or not map[m] then return "no test module " .. name end
	local place = Instance.new("Folder") -- tests build here
	place.Name, place.Parent = "GameTest", workspace
	local said = {}
	local con = LogService.MessageOut:Connect(function(text, kind)
		if #said < 200 then table.insert(said, (kind == Enum.MessageType.MessageOutput and "" or kind.Name .. ": ") .. text) end
	end)
	local t = Lab.kit(g)
	function t.text(module) return map[module] and get(map[module]) end -- the file behind a module, as it is on the disk now. nil = not one of ours
	local drawn = 0 -- pictures. A monitor that has gone to sleep gets none: then nothing moves, and every test with an animation fails
	local eye = game:GetService("RunService").PreRender:Connect(function() drawn += 1 end)
	local finished, trouble = false, nil
	local thread = task.spawn(function()
		local ok, err = xpcall(function()
			local fn = load(m)
			if type(fn) == "function" then fn(t) else t.log("the module returned no function(t)") end
		end, function(e) return tostring(e) .. "\n" .. debug.traceback(nil, 2) end)
		if not ok then trouble = err end
		finished = true
	end)
	local t0 = os.clock()
	while not finished and os.clock() - t0 < seconds do g.pause = os.clock(); task.wait(0.05) end
	if not finished then pcall(task.cancel, thread); trouble = "stopped after " .. seconds .. " seconds" end
	trouble = g.stop or trouble
	task.wait(0.1)
	g.over = true
	con:Disconnect(); eye:Disconnect()
	sweep()
	if os.clock() - t0 > 1 and drawn < (os.clock() - t0) * 5 then table.insert(out, "ATTENTION: Studio has drawn only " .. drawn .. " pictures. The monitor sleeps or the window is covered: tests with animations fail then. Wake it with Studio/Tools/awake.ps1") end
	for _, line in t.lines do table.insert(out, line) end
	if trouble then table.insert(out, "ERROR  " .. tostring(trouble)) end
	if #said > 0 then table.insert(out, "--- printed:"); for _, s in said do table.insert(out, s) end end
	local after, free = Lab.pc()
	table.insert(out, string.format("%s: %d passed, %d failed, %.1f s  (Studio: %d MB, %+d. Free on this PC: %d MB)", name, t.passed, t.failed + (trouble and 1 or 0), os.clock() - t0, after, after - before, math.min(free, 1e6)))
	return table.concat(out, "\n")
end

function Lab.serve(waiting) -- waiting = seconds since 1970: jobs handed in since then without an answer are still open (somebody has started a newer bench meanwhile). Without it all old jobs count as done
	local me, older = { jobs = 0, alive = os.clock() }, shared.lab
	shared.lab = me -- a newer bench stops the older one, after the test that it is doing
	while older and older.busy do task.wait(0.2) end -- never two tests at once
	if older then task.wait(1.5) end -- it still writes its last answer
	local undo = game:GetService("ChangeHistoryService")
	undo:SetEnabled(false) -- Studio would remember every little step of every test, to undo it
	post("now.txt", "idle")
	local done = {}
	for id in string.gmatch(get("Export/lab/queue.txt") or "", "[^%s]+") do -- old jobs
		local young = waiting and (tonumber(string.sub(id, 1, 10)) or 0) >= waiting
		done[id] = not (young and get("Export/lab/" .. id .. ".out.txt") == nil)
	end
	while shared.lab == me do
		me.alive = os.clock()
		for id in string.gmatch(get("Export/lab/queue.txt") or "", "[^%s]+") do
			if not done[id] and shared.lab == me then
				done[id] = true
				local job = get("Export/lab/" .. id .. ".job.txt")
				if job then
					local lines = string.split((string.gsub(job, "\r", "")), "\n")
					local head = table.remove(lines, 1) or ""
					side = string.match(head, "%s@(%S+)%s*$") or ""
					head = string.gsub(head, "%s@%S+%s*$", "")
					local files = {}
					for _, l in lines do if l ~= "" then table.insert(files, l) end end
					local _, answer
					post("now.txt", os.date("%H:%M:%S ") .. id .. " " .. head .. (side ~= "" and " @" .. side or ""))
					me.busy = true
					local taken, free = 0, math.huge
					if head ~= "check" then taken, free = Lab.pc() end
					if game:GetService("RunService"):IsRunning() then answer = "Studio is playing, try again later"
					elseif head == "check" then _, answer = pcall(Lab.check, files)
					elseif head == "clean" then _, answer = pcall(Lab.clean)
					elseif taken > FULL then answer = "Studio has taken " .. taken .. " MB. Close the place, open it again and start the bench anew, before this PC crashes"
					elseif free < ROOM then answer = "This PC has only " .. free .. " MB of free RAM. Close something, then try again"
					elseif head == "install" then
						_, answer = pcall(function()
							local n, bad = Lab.install(files, false)
							return "installed " .. n .. " files" .. (#bad > 0 and "\n" .. table.concat(bad, "\n") or "")
						end)
					else
						local name, seconds, want = string.match(head, "^run (%S+)%s*(%d*)%s*(%S*)")
						_, answer = pcall(Lab.run, files, name, tonumber(seconds) or 60, want)
					end
					side = ""
					me.jobs += 1
					me.busy = false
					post("now.txt", "idle")
					post(id .. ".out.txt", tostring(answer))
				end
				break -- read the line anew: somebody may have put a short test to the front of it
			end
		end
		task.wait(0.5)
	end
	if shared.lab == nil then undo:SetEnabled(true) end
end

return Lab
