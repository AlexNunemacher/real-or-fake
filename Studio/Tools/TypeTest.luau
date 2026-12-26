--[[
	REAL OR FAKE - does the type checker of Studio run away on one of our files?
	Studio looks through every script of a place in the background. On 2026-12-25 it could not finish Builder/Studs.luau: it took 1 GB more every ten seconds,
	also after the place was closed, until this PC had nothing left. Only a restart of Studio stops that. The cure: write ": any" behind the values of the functions in that file.
	Run this when Studio suddenly eats memory, or after a new file with much arithmetic on lists of lists.

	Use an EMPTY place for it (a new Baseplate, HttpService.HttpEnabled = true), never the game itself. The file server must run (serve.ps1).
	local Test = require(m)                       m = a new ModuleScript with this text in it
	task.spawn(Test.run)                          puts all files into the place, group by group, and watches the memory of Studio for half a minute each. Test.run(4) = only the 4th group
	task.spawn(Test.each, { "Kit", "Studs" })     builder files one after the other, in this order: which one is it? About 6 seconds for each
	Test.log                                      what it has found so far. RUNAWAY = close Studio at once
]]
local HttpService = game:GetService("HttpService")
local BASE = "http://localhost:8766/"
local LONG, MUCH = 30, 900 -- seconds, MB
local Test = { log = {}, bad = nil }
local HOMES = { Shared = game:GetService("ReplicatedStorage"), Server = game:GetService("ServerScriptService"), Client = game:GetService("StarterPlayer").StarterPlayerScripts }

local function get(path) return HttpService:GetAsync(BASE .. "Studio/" .. path, true) end
local function taken() return tonumber(string.match(HttpService:GetAsync(BASE .. "__memory", true), "^%d+")) end -- MB. Studio itself does not know what its checker takes
local function say(text) table.insert(Test.log, text) end
local function folder(parent, name)
	local f = parent:FindFirstChild(name) or Instance.new("Folder")
	f.Name, f.Parent = name, parent
	return f
end
local function put(parent, name, path)
	local class = "ModuleScript"
	if string.sub(name, -7) == ".server" then class, name = "Script", string.sub(name, 1, -8) elseif string.sub(name, -7) == ".client" then class, name = "LocalScript", string.sub(name, 1, -8) end
	local s = Instance.new(class)
	if class ~= "ModuleScript" then s.Enabled = false end
	s.Name, s.Source, s.Parent = name, get(path), parent
end
local function watch(name, before, seconds) -- true = calm
	local t0, now, most = os.clock(), before, before
	while os.clock() - t0 < seconds do
		task.wait(1.5)
		now = taken()
		most = math.max(most, now)
		if now - before > MUCH and now >= most - 50 and os.clock() - t0 > 12 then
			Test.bad = name
			say(string.format("RUNAWAY %s: +%d MB after %.0f s. Close Studio now!", name, now - before, os.clock() - t0))
			return false
		end
	end
	say(string.format("ok %s: +%d MB at most, +%d MB at the end", name, most - before, now - before))
	return true
end

function Test.builder() -- the names in the order of Builder/Reload.luau
	local list = {}
	for n in string.gmatch(string.match(get("Builder/Reload.luau"), "local FILES = (%b{})"), '"([^"]+)"') do table.insert(list, n) end
	return list
end
function Test.each(names)
	local home = folder(game:GetService("ServerStorage"), "MapBuilder")
	for _, n in names do
		local before = taken()
		put(home, n, "Builder/" .. n .. ".luau")
		if not watch(n, before, 5) and not watch(n, before, 13) then return end
	end
	say("end")
end
function Test.run(only)
	local home = folder(game:GetService("ServerStorage"), "MapBuilder")
	local groups = { { "the building files", {} }, { "the items", {} }, { "the scripts of the market", {} }, { "the game code", {} } }
	for _, n in Test.builder() do table.insert(groups[string.find(n, "^Items%u") and 2 or 1][2], { home, n, "Builder/" .. n .. ".luau" }) end
	for _, q in { "ItemIdle.client", "ItemMotion", "Loading.client", "MarketFolk.client", "MarketLife.client", "MarketTools", "ShopCamera.client" } do
		table.insert(groups[3][2], { folder(game:GetService("ReplicatedStorage"), "MarketScripts"), q, "Scripts/" .. q .. ".luau" })
	end
	for path in string.gmatch(get("Game/files.txt"), "[^\r\n]+") do
		local kind, name = string.match(path, "^Game/(%a+)/(.+)%.luau$")
		if HOMES[kind] then table.insert(groups[4][2], { folder(HOMES[kind], "Game"), name, path }) end
	end
	for i, g in groups do
		if only and only ~= i then continue end
		local before = taken()
		for _, q in g[2] do put(q[1], q[2], q[3]) end
		if not watch(#g[2] .. " files: " .. g[1], before, LONG) then return end
	end
	say("end")
end

return Test
