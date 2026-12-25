--[[
	REAL OR FAKE - saving that does not lose anything. Only this file talks to the data stores of Roblox.

	local s = Store.open("Players_v1")
	local ok, value = s:update("User_5", function(old) return new end, { 5 })      waits for the answer
	             The function gets what stands there (or nil) and returns what shall stand there. nil = leave it, then it must not have changed old.
	             It only calculates: Roblox may call it several times. It must not wait and must not change anything outside.
	             The last argument are the UserIds this belongs to, or nothing.
	             One after another per key. 5 tries with pauses of 1, 2, 4 and 8 seconds.
	             ok = true    value is what stands in the store now, also when the function left it
	             ok = false   no answer, value is the reason. It may be written all the same! Never act as if it was not, ask again with the same update
	local ok, value = s:read("User_5")       what stands there right now. One try
	local o = Store.ordered("Eyes_v1")       whole numbers for the boards. One try each
	             o:set(key, n) -> ok         o:top(8) -> ok, { { key, n }, ... }      the highest first
	Store.flush(25) -> bool                  the server closes: waits until everything is written, but not longer than 25 seconds
	Store.real                               false = everything lies in memory and is gone afterwards: in Edit, in tests, and when you play in Studio without Config.SAVE.studio

	TESTS    Store.memory()                  use memory and start empty. No pauses. Whatever Roblox would refuse stops the test with an error
	         Store.trouble = function(what, key) return "no answer", written end
	             It is asked before every request and may wait. what = "update", "read", "set" or "top". A text = this request fails with it.
	             written = true: it was written all the same, only the answer got lost
]]
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage").Game.Config)

local STUDIO = RunService:IsStudio()
local PAUSES = { 1, 2, 4, 8 } -- seconds before the second, third, fourth and fifth try
local LETTERS = 50 -- Roblox refuses longer names and keys

local Store = { real = not STUDIO or RunService:IsRunning() and Config.SAVE.studio, trouble = nil }
local lines = {} -- [store/key] = threads that wait for their turn. Never two requests for one key at the same time: a late try could overwrite something newer
local unsure = {} -- [store/key] = true: the last update got no answer. Whoever wanted it asks again soon, so flush waits for him

local function legal(word)
	assert(type(word) == "string" and #word >= 1 and #word <= LETTERS, "Store: a name or a key has 1 to " .. LETTERS .. " letters, not: " .. tostring(word))
	return word
end

---------------------------------------------------------------- the requests, as Roblox does them
local roblox = {}
function roblox.update(name, key, fn) return (DataStoreService:GetDataStore(name):UpdateAsync(key, fn)) end
function roblox.read(name, key)
	local options = Instance.new("DataStoreGetOptions")
	options.UseCache = false -- or the answer can be 4 seconds old
	return (DataStoreService:GetDataStore(name):GetAsync(key, options))
end
function roblox.set(name, key, n) DataStoreService:GetOrderedDataStore(name):SetAsync(key, n) end
function roblox.top(name, _, count) return DataStoreService:GetOrderedDataStore(name):GetSortedAsync(false, count):GetCurrentPage() end

---------------------------------------------------------------- the same in memory. It must not be kinder than Roblox, or the tests would lie
local memory = {}
local shelves = {} -- [name of the store][key] = JSON text
local function shelf(name)
	shelves[name] = shelves[name] or {}
	return shelves[name]
end
local function toText(v) return HttpService:JSONEncode({ v }) end
local function toValue(text) return text and HttpService:JSONDecode(text)[1] end

local function check(v, path) -- an error for everything that Roblox refuses or that would come back changed
	local function no(why) error("Store: " .. path .. " " .. why, 0) end
	local kind = type(v)
	if #path > 500 then no("contains itself") end
	if kind == "table" then
		local list, n = #v > 0, 0
		for k, x in v do
			n += 1
			if type(k) ~= (list and "number" or "string") then no("has the key " .. tostring(k) .. ". A table can have texts as keys, or be a list, never both and no other keys") end
			check(k, path .. "." .. tostring(k))
			check(x, path .. "." .. tostring(k))
		end
		if list and n ~= #v then no("is a list with holes") end
	elseif kind == "string" then
		if not utf8.len(v) then no("has broken letters") end
	elseif kind == "number" then
		if v ~= v or math.abs(v) == math.huge then no("is not a real number: " .. tostring(v)) end
	elseif kind ~= "boolean" then no("is a " .. typeof(v) .. ", that cannot be saved") end
end

function memory.update(name, key, fn)
	local place = shelf(name)
	local function call()
		local thread = coroutine.create(fn)
		local ok, new = coroutine.resume(thread, toValue(place[key]))
		if not ok then error(new, 0) end
		if coroutine.status(thread) ~= "dead" then error("Store: the function for " .. name .. "/" .. key .. " waits. It must only calculate", 0) end
		return new
	end
	call() -- Roblox may call it several times, so here it always happens
	local new = call()
	if new == nil then return nil end
	check(new, name .. "/" .. key)
	place[key] = toText(new)
	return toValue(place[key])
end
function memory.read(name, key) return toValue(shelf(name)[key]) end
function memory.set(name, key, n)
	if type(n) ~= "number" or n % 1 ~= 0 then error("Store: " .. name .. "/" .. key .. " needs a whole number, not " .. tostring(n), 0) end
	shelf("ordered " .. name)[key] = n
end
function memory.top(name, _, count)
	if count % 1 ~= 0 or count < 1 or count > 100 then error("Store: top gives 1 to 100 entries, not " .. tostring(count), 0) end
	local list = {}
	for key, n in shelf("ordered " .. name) do table.insert(list, { key = key, value = n }) end
	table.sort(list, function(a, b) return a.value > b.value or a.value == b.value and a.key < b.key end)
	return table.move(list, 1, math.min(count, #list), 1, {})
end

---------------------------------------------------------------- one request -> ok, answer or reason
local function ask(what, name, key, x)
	if Store.real then return pcall(roblox[what], name, key, x) end
	local text, written
	if Store.trouble then text, written = Store.trouble(what, key) end
	if text and not written then return false, text end
	local answer = memory[what](name, key, x) -- no pcall: a mistake in here has to stop the test
	if text then return false, text end
	return true, answer
end

local function tries(name, key, fn, userIds)
	local ok, value
	for i = 0, #PAUSES do
		if i > 0 and Store.real then task.wait(PAUSES[i]) end
		local seen
		ok, value = ask("update", name, key, function(old)
			seen = old -- the last call counts
			local new = fn(old)
			if new == nil then return nil end
			return new, userIds
		end)
		if ok and value == nil then value = seen end -- the function left it, and then Roblox answers nothing
		if ok then break end
	end
	return ok, value
end

---------------------------------------------------------------- for everybody
local Shelf = {}
Shelf.__index = Shelf
function Shelf:update(key, fn, userIds)
	local line = self.name .. "/" .. legal(key)
	if lines[line] then
		table.insert(lines[line], coroutine.running())
		coroutine.yield()
	else
		lines[line] = {}
	end
	local fine, ok, value = pcall(tries, self.name, key, fn, userIds)
	unsure[line] = fine and not ok or nil
	local after = table.remove(lines[line], 1)
	if after then task.spawn(after) else lines[line] = nil end
	if not fine then error(ok, 0) end -- only in memory: the function made a mistake, or Roblox would refuse what it returned
	if not ok and Store.real then warn("Store " .. line .. ": " .. tostring(value)) end
	return ok, value
end
function Shelf:read(key) return ask("read", self.name, legal(key)) end

local Ordered = {}
Ordered.__index = Ordered
function Ordered:set(key, n) return ask("set", self.name, legal(key), n) end
function Ordered:top(count)
	local ok, page = ask("top", self.name, nil, count)
	if not ok then return false, page end
	local list = {}
	for i, q in page do list[i] = { q.key, q.value } end
	return true, list
end

local function named(name) return legal((STUDIO and "Test_" or "") .. legal(name)) end -- what we try out in Studio must never touch the saved games of the players
function Store.open(name) return setmetatable({ name = named(name) }, Shelf) end
function Store.ordered(name) return setmetatable({ name = named(name) }, Ordered) end

function Store.flush(seconds)
	local till = os.clock() + seconds
	while next(lines) or next(unsure) do
		if os.clock() >= till then return false end
		task.wait()
	end
	return true
end

function Store.memory()
	Store.real, Store.trouble = false, nil
	shelves, unsure = {}, {}
end

return Store
