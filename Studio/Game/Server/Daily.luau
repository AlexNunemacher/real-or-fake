--[[
	REAL OR FAKE - the Fake of the Day: one thing, the same for every player in the world, one guess a day. It stands in the round tent.
	The day changes at midnight UTC, also while the server runs.

	Daily.start()   Daily.step(now)
	Daily.card(player, 6)      only for the door for testing: his card gets so many marks, and he may guess again today
	Wishes     daily -> { key } of a copy in the player's drawer        vote -> right or wrong, once per player and day
	Message    daily: { fooled } to everybody when the numbers have changed, the whole table after a guess and at midnight
	               fooled = { n = guesses of today, wrong = so many of them were wrong }, false = we do not know it yet. Rules.fooled makes words out of it
	               card = { marks = { true, false }, full = so many cards were full }

	HOW MANY WERE FOOLED   counts the guesses of all servers. Every server collects its own and writes them once a minute into one key per day, as a packet
	               with a number of its own: when only the answer of the store got lost, the same packet comes again and is not counted twice.
	               Nobody ever sees a number that was not counted: until the store has answered on this day for the first time there is none.
	THE CARD       Every guess is a mark, right or wrong. Config.DAILY.days of them make it full: one more golden eye for the sign of his shop (Cards in Live.Shops),
	               and some throws. The next guess begins a new one. A day without a guess costs nothing.
]]
local Game = game:GetService("ReplicatedStorage").Game
local Config, Net = require(Game.Config), require(Game.Net)
local S = script.Parent
local Bus, Live, Store, Forge = require(S.Bus), require(S.Live), require(S.Store), require(S.Forge)
local Profiles, Stock, Models, Shops, Offers = require(S.Profiles), require(S.Stock), require(S.Models), require(S.Shops), require(S.Offers)
local Daily = { rng = Random.new() }

local DAYS = Config.DAILY.days
local SEEN = 60 -- so many packet numbers the key remembers
local TELL = 5 -- seconds: more often nobody needs a new number

local store
local day, item, flaws
local total = nil -- { right, wrong } of all servers. nil = the store has not answered on this day
local fresh = { right = 0, wrong = 0 } -- guesses that are in no packet yet
local packets = {} -- { day, id, right, wrong }: on the way to the store
local busy, told = false, false -- told = the numbers that everybody has heard
local nextSync, nextTell = 0, 0
local drawer = {} -- [player] = key of the copy he looks at
local model

---------------------------------------------------------------- the numbers of the day
local function fooled()
	if not total then return false end
	local right, wrong = total.right + fresh.right, total.wrong + fresh.wrong
	for _, q in packets do if q.day == day then right += q.right; wrong += q.wrong end end
	return { n = right + wrong, wrong = wrong }
end
local function pack()
	if fresh.right + fresh.wrong == 0 then return end
	table.insert(packets, { day = day, id = Daily.rng:NextInteger(1, 2 ^ 31), right = fresh.right, wrong = fresh.wrong })
	fresh.right, fresh.wrong = 0, 0
end
local function exchange() -- waits. It can be the next day already when the answer comes
	pack()
	local heard = false
	while packets[1] do
		local q = packets[1]
		local ok, now = store:update(tostring(q.day), function(old)
			old = old or { right = 0, wrong = 0, seen = {} }
			if table.find(old.seen, q.id) then return nil end -- it has arrived already, only the answer got lost
			local seen = table.clone(old.seen)
			table.insert(seen, q.id)
			while #seen > SEEN do table.remove(seen, 1) end
			return { right = old.right + q.right, wrong = old.wrong + q.wrong, seen = seen }
		end)
		if not ok then return end -- the same packet again next time
		table.remove(packets, 1)
		if q.day == day then total, heard = now, true end
	end
	if heard then return end
	local d = day
	local ok, now = store:read(tostring(d))
	if ok and d == day then total = now or { right = 0, wrong = 0 } end -- nothing stands there: nobody in the world has guessed yet
end
local function sync()
	if busy then return end
	busy = true
	local ok, err = pcall(exchange)
	busy = false
	if not ok then warn("Daily: " .. tostring(err)) end
end

---------------------------------------------------------------- his card
local function sign(player, full) -- so many golden eyes his shop has
	local plot = Shops.plot(player)
	if plot then Live.set(Live.shop(plot), { Cards = full }) end
end
local function mark(player, data, right)
	local card = data.card
	if #card.marks >= DAYS then card.marks = {} end
	table.insert(card.marks, right)
	if #card.marks == DAYS then
		card.full += 1
		Offers.throws(player, Config.DAILY.throws)
		sign(player, card.full)
	end
	Bus.fire("card", player, right, #card.marks, card.full)
end

---------------------------------------------------------------- the thing of the day
local function truth() return item.fake and "fake" or "real" end
local function all(player) -- what this player may know
	local data = Profiles.get(player)
	if not data then return nil end
	local q, marks = data.daily, data.card.marks
	local done = q ~= nil and q.day >= day
	local out = {
		day = day, id = item.id, done = done, fooled = fooled(),
		card = { marks = (done or #marks < DAYS) and table.clone(marks) or {}, full = data.card.full }, -- it was full before today: he sees the new one that his next guess begins
	}
	if done then
		out.fake, out.right = q.fake, q.right
		out.truth, out.tier, out.flaws = truth(), item.fake and item.fake.tier, flaws
	end
	return out
end
local function anew(player) -- he has not guessed yet
	local news = all(player)
	for _, k in { "fake", "right", "truth", "tier", "flaws" } do if news[k] == nil then news[k] = false end end -- away with the answer of the day before
	Net.send(player, "daily", news)
end
local function forget(player)
	if drawer[player] then Models.drop(player, drawer[player]); drawer[player] = nil end
end
local function show() -- into the glass case
	if model then model:Destroy(); model = nil end
	local tent = workspace:FindFirstChild("Map")
	for _, name in { "FakeOfDay", "Fake of the Day" } do tent = tent and tent:FindFirstChild(name) end
	local spot = tent and tent:FindFirstChild("DailyItem")
	if not spot then return end
	local sample = tent:FindFirstChild("Sample", true)
	if sample then Models.hide(sample, true) end
	local room = Config.ROOM.daily
	model = Models.full(item, Models.world("Daily", "Item"), spot.CFrame, room[1], room[2], room[3])
end
local function begin(d)
	if day then pack() end -- these guesses belong to the day before
	day, item = d, Forge.daily(d)
	flaws = Forge.flaws(item)
	total, told = nil, false
	for player in drawer do forget(player) end
	show()
	for player in Profiles.all() do anew(player) end
end

function Daily.step(now)
	local d = math.floor(Profiles.time() / 86400)
	if d > day then
		begin(d)
		nextSync = now + Daily.rng:NextNumber(1, 20) -- or all servers of the world ask in the same second
	end
	if now >= nextSync then
		nextSync = now + Config.SAVE.daily
		task.spawn(sync)
	end
	if now >= nextTell then
		nextTell = now + TELL
		local new = fooled()
		if new and not (told and told.n == new.n and told.wrong == new.wrong) then told = new; Net.all("daily", { fooled = new }) end
	end
end

function Daily.card(player, n)
	local data = Profiles.get(player)
	if not data then return end
	data.card.marks, data.daily = {}, nil
	for i = 1, math.clamp(n, 0, DAYS) do data.card.marks[i] = i % 3 ~= 0 end -- every third guess was wrong
	anew(player)
end

function Daily.start()
	store = Store.open("Daily_v1")
	begin(math.floor(Profiles.time() / 86400))
	Bus.hello("daily", all)
	Bus.on("closing", function() pack(); task.spawn(sync) end) -- the guesses of the last minute count too. Main waits until they are written
	Bus.on("ready", function(player, data) sign(player, data.card.full) end)
	Bus.on("leaving", function(player)
		forget(player)
		sign(player, 0)
	end)

	Net.handle("daily", {}, function(player)
		if not Profiles.get(player) then return false, "loading" end
		drawer[player] = drawer[player] or Models.give(player, item) -- only one copy, however often he asks
		return true, { key = drawer[player] }
	end)
	Net.handle("vote", { fake = "bool" }, function(player, wish)
		local data = Profiles.get(player)
		if not data then return false, "loading" end
		if data.daily and data.daily.day >= day then return false, "You have guessed already today!" end
		if not drawer[player] then return false, "Here is a new one. Look at it first!" end -- midnight came while he was looking
		local right = wish.fake == (item.fake ~= nil)
		data.daily = { day = day, fake = wish.fake, right = right }
		if Profiles.safe(player) then -- somebody whose game could not be loaded can come back and guess again
			local k = right and "right" or "wrong"
			fresh[k] += 1
		end
		forget(player)
		local coins = right and Config.DAILY.right or Config.DAILY.wrong
		Stock.earn(player, coins, "daily")
		mark(player, data, right)
		Bus.fire("called", player, right, item, "daily")
		local now = all(player)
		Net.send(player, "daily", now)
		return true, { right = right, truth = now.truth, tier = now.tier, flaws = flaws, coins = coins, eye = right and Config.EYE.daily or 0, fooled = now.fooled, card = now.card }
	end)
end

return Daily
