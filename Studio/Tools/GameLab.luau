--[[
	REAL OR FAKE - the test bench for the game code. Runs in Studio (Edit, local place) and does the jobs that Studio/Tools/lab.sh hands in.
	A job is a text file Studio/Export/lab/<id>.job.txt:   first line = check | run <Test> <seconds> <stand-ins> | install, then all files of Studio/Game.
	check     compiles every file and names the lines with mistakes
	run       runs Studio/Game/Tests/<Test>.luau. The code is NOT put into the place: empty ModuleScripts stand for the files (so script.Parent.X and
	          ReplicatedStorage.Game.X work as in the game), and require gets the text straight from the file. Studio loses memory for every changed script,
	          this way hundreds of tests cost nothing. Every run starts fresh: no module remembers the run before
	install   really puts the code into the place, for playing
	The answer comes back as Studio/Export/lab/<id>.out.txt.

	Start it in Edit:   local m = Instance.new("ModuleScript"); m.Source = <this file>; task.spawn(require(m).serve)
	Stop it:            shared.lab = nil
]]
local Http = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local BASE = "http://localhost:8766/Studio/"
local Lab = {}

local function get(path)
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
-- A server module that does not exist yet is replaced by Tests/Stand/<name>.luau. want = "Stock,Models": use the stand-ins of these also when the real ones are there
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
-- a require that reads the files. Every loader has its own memory
local function loader(map)
	local done, busy, load = {}, {}, nil
	load = function(m)
		local path = map[m]
		if not path then return require(m) end -- MapBuilder and other real modules
		if done[m] then return done[m][1] end
		if busy[m] then error("circle: " .. path .. " needs itself", 2) end
		busy[m] = true
		local text, why = get(path)
		if not text then error(path .. " is not readable: " .. tostring(why), 2) end
		local fn, err = loadstring("local script, require = ...; " .. text, (string.gsub(string.gsub(path, "^Game/", ""), "%.luau$", "")))
		if not fn then error(tostring(err), 2) end
		done[m] = { fn(m, load) }
		busy[m] = nil
		if done[m][1] == nil then error(path .. " returns nothing", 2) end
		return done[m][1]
	end
	return load
end
-- what a test may leave behind
local function sweep()
	local shared = game:GetService("ReplicatedStorage")
	for _, q in { { workspace, "GameTest" }, { workspace, "GameWorld" }, { shared, "Live" }, { shared, "GameNet" } } do local x = q[1]:FindFirstChild(q[2]); if x then x:Destroy() end end
	for _, k in { "Phase", "PhaseEnds", "Day", "DayLength", "NextAuction", "Look", "Special", "Reveal" } do workspace:SetAttribute(k, nil) end -- nothing of a test is saved with the place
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
function Lab.kit()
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
	local map = tree(files, want)
	local load = loader(map)
	local m = game:GetService("ServerStorage"):FindFirstChild("GameTests") and game:GetService("ServerStorage").GameTests:FindFirstChild(name)
	if not m or not map[m] then return "no test module " .. name end
	local place = Instance.new("Folder") -- tests build here
	place.Name, place.Parent = "GameTest", workspace
	local said = {}
	local con = LogService.MessageOut:Connect(function(text, kind)
		if #said < 200 then table.insert(said, (kind == Enum.MessageType.MessageOutput and "" or kind.Name .. ": ") .. text) end
	end)
	local t = Lab.kit()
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
	while not finished and os.clock() - t0 < seconds do task.wait(0.05) end
	if not finished then pcall(task.cancel, thread); trouble = "stopped after " .. seconds .. " seconds" end
	task.wait(0.1)
	con:Disconnect()
	sweep()
	for _, line in t.lines do table.insert(out, line) end
	if trouble then table.insert(out, "ERROR  " .. tostring(trouble)) end
	if #said > 0 then table.insert(out, "--- printed:"); for _, s in said do table.insert(out, s) end end
	table.insert(out, string.format("%s: %d passed, %d failed, %.1f s", name, t.passed, t.failed + (trouble and 1 or 0), os.clock() - t0))
	return table.concat(out, "\n")
end

function Lab.serve()
	local me = { jobs = 0, alive = os.clock() }
	shared.lab = me -- a newer bench stops the older one
	local done = {}
	for id in string.gmatch(get("Export/lab/queue.txt") or "", "[^%s]+") do done[id] = true end -- old jobs
	while shared.lab == me do
		me.alive = os.clock()
		for id in string.gmatch(get("Export/lab/queue.txt") or "", "[^%s]+") do
			if not done[id] and shared.lab == me then
				done[id] = true
				local job = get("Export/lab/" .. id .. ".job.txt")
				if job then
					local lines = string.split((string.gsub(job, "\r", "")), "\n")
					local head = table.remove(lines, 1)
					local files = {}
					for _, l in lines do if l ~= "" then table.insert(files, l) end end
					local _, answer
					if game:GetService("RunService"):IsRunning() then answer = "Studio is playing, try again later"
					elseif head == "check" then _, answer = pcall(Lab.check, files)
					elseif head == "install" then
						_, answer = pcall(function()
							local n, bad = Lab.install(files, false)
							return "installed " .. n .. " files" .. (#bad > 0 and "\n" .. table.concat(bad, "\n") or "")
						end)
					else
						local name, seconds, want = string.match(head, "^run (%S+)%s*(%d*)%s*(%S*)")
						_, answer = pcall(Lab.run, files, name, tonumber(seconds) or 60, want)
					end
					me.jobs += 1
					post(id .. ".out.txt", tostring(answer))
				end
			end
		end
		task.wait(0.5)
	end
end

return Lab
