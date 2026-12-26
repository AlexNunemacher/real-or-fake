--[[
	REAL OR FAKE - the four leaderboards on the terrace and the newspaper at the gate.

	Boards.start()   Boards.step(now)
	    Richest = coins      Bluff = people fooled      Collectors = different things found      Eyes = Eye Points
	    The best 8 of all servers come from the store. Who is here right now stands there with his number of this moment, so a board is never empty.
	Boards.names = function({ "5", "8" }) return { ["5"] = "Mia" } end      waits. A test can replace it
	The newspaper: the biggest news of this server. It stays until something bigger happens, or two market days later. No name ever stands beside something that was lost.
	What a fake has brought is no news, only how many it has fooled. So the first own one, that all computer bidders believe (Auction), is no news at all.
]]
local UserService = game:GetService("UserService")
local Game = game:GetService("ReplicatedStorage").Game
local Config, Rules, Catalog = require(Game.Config), require(Game.Rules), require(Game.Catalog)
local S = script.Parent
local Bus, Live, Store, Profiles, Stock, Drops = require(S.Bus), require(S.Live), require(S.Store), require(S.Profiles), require(S.Stock), require(S.Drops)
local Boards = { rng = Random.new() }

local ROWS, SHOW = 8, 5 -- places on a board, and seconds until it is written again
local LETTERS, NAME = 30, 14 -- so long is a headline, and a name in it
local LIST = {
	{ name = "Richest", of = function(player) return Stock.all(player) end },
	{ name = "Bluff", of = function(_, data) return data.stats.fooled or 0 end },
	{ name = "Collectors", of = function(_, data) local n = 0; for _ in data.found do n += 1 end return n end },
	{ name = "Eyes", of = function(_, data) return data.eye end },
}
local names = {} -- [UserId as text] = name
local due = {} -- [player] = when his numbers are written next
local line, writing, shut = {}, false, false -- line = { board, id, n }: numbers that wait to be written, one after the other
local nextShow = 0

---------------------------------------------------------------- the store
local function write() -- waits
	if writing then return end
	writing = true
	while line[1] and not shut do
		local w = table.remove(line, 1)
		local ok, good = pcall(w.board.store.set, w.board.store, w.id, w.n)
		if ok and good then w.board.saved[w.id] = w.n end -- otherwise the next round tries it again
	end
	writing = false
end
local function collect(player, data) -- his numbers, as far as they have changed
	if not Profiles.safe(player) then return end
	local id = tostring(player.UserId)
	for _, board in LIST do
		local n = board.of(player, data)
		if n > 0 and board.saved[id] ~= n then
			local old
			for _, w in line do if w.board == board and w.id == id then old = w end end
			if old then old.n = n else table.insert(line, { board = board, id = id, n = n }) end
		end
	end
	if line[1] then task.spawn(write) end
end
function Boards.names(ids)
	local list, out = {}, {}
	for _, id in ids do table.insert(list, tonumber(id)) end
	for _, q in UserService:GetUserInfosByUserIdsAsync(list) do out[tostring(q.Id)] = q.DisplayName end
	return out
end
local function read(board) -- waits
	if board.reading then return end
	board.reading = true
	local ok, good, rows = pcall(board.store.top, board.store, ROWS)
	if ok and good then
		board.top = rows
		local missing = {}
		for _, r in rows do if not names[r[1]] then table.insert(missing, r[1]) end end
		if missing[1] then
			local fine, found = pcall(Boards.names, missing)
			for id, name in fine and found or {} do names[id] = name end
		end
	end
	board.reading = false
end

---------------------------------------------------------------- what stands on them
local function show(board)
	local list, here = {}, {}
	for player, data in Profiles.all() do
		if Profiles.safe(player) then
			local id, n = tostring(player.UserId), board.of(player, data)
			here[id] = true
			if n > 0 then table.insert(list, { player.DisplayName, n, id }) end
		end
	end
	for _, r in board.top do
		if not here[r[1]] and names[r[1]] then table.insert(list, { names[r[1]], r[2], r[1] }) end
	end
	table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[3] < b[3] end)
	Live.board(board.name, list)
end

---------------------------------------------------------------- the newspaper
local paper = { weight = 0, day = 0 }
local today = 1
local function front(weight) -- is it big enough?
	if weight <= paper.weight and today - paper.day < 2 then return false end
	paper.weight, paper.day = weight, today
	return true
end
local function news(weight, player, text) -- text comes after the name: " FOOLED 5 BIDDERS!"
	if not front(weight) then return end
	local name = player.DisplayName
	local n, room = utf8.len(name), math.min(NAME, LETTERS - #text)
	if not n or n == 0 then name = "SOMEBODY" elseif n > room then name = string.sub(name, 1, utf8.offset(name, room + 1) - 1) end
	Live.text("Headline", string.upper(name) .. text)
end
local function paperStart()
	Live.text("Headline", Drops.news() or "WHO SPOTS THE FIRST FAKE?")
	Bus.on("drop", function() if front(200) then Live.text("Headline", Drops.news()) end end)
	Bus.on("fooled", function(player, _, count) if count >= 2 then news(10 + count * 5, player, " FOOLED " .. count .. " BIDDERS!") end end) -- people and bots
	Bus.on("sold", function(player, item, price, by) if by == "auction" and not item.fake and price >= 500 then news(price / 100, player, " GOT " .. Rules.short(price) .. " TONIGHT!") end end)
	Bus.on("bought", function(player, item, _, from) if from == "auction" and not item.fake and Catalog.items[item.id].level == "Mythic" then news(150, player, " WON A MYTHIC!") end end)
	Bus.on("claimed", function(player, _, answer) if answer == "odd" then news(60, player, " FOUND A TREASURE!") end end)
	Bus.on("caught", function(player, item) if item.fake and item.fake.tier == "Perfect" then news(25, player, " CAUGHT A TOP FAKE!") end end)
	Bus.on("rank", function(player, n)
		local name = string.upper(Config.RANKS[n].name)
		if n >= 3 then news(n * 12, player, (string.find(name, "^[AEIOU]") and " IS AN " or " IS A ") .. name .. " NOW!") end
	end)
	Bus.on("phase", function(_, _, day) today = day end)
end

function Boards.step(now)
	for i, board in LIST do -- one after the other, never all in the same moment
		board.due = board.due or now + 2 + i * 4
		if now >= board.due then board.due = now + Config.SAVE.boards; task.spawn(read, board) end
	end
	for player, data in Profiles.all() do
		due[player] = due[player] or now + Boards.rng:NextNumber(0.2, 1) * Config.SAVE.boards
		if now >= due[player] then due[player] = now + Config.SAVE.boards; collect(player, data) end
	end
	if now >= nextShow then
		nextShow = now + SHOW
		for _, board in LIST do show(board) end
	end
end

function Boards.start()
	for _, board in LIST do board.store, board.top, board.saved = Store.ordered(board.name .. "_v1"), {}, {} end
	Bus.on("leaving", function(player, data)
		due[player] = nil
		if not shut then collect(player, data) end
	end)
	Bus.on("closing", function() shut = true end) -- the last seconds of a server belong to the saved games
	paperStart()
end

return Boards
