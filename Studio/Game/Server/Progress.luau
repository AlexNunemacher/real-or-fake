--[[
	REAL OR FAKE - what a player has reached: Eye Points, reputation, his Guidebook, his numbers, and what he could do next.
	It listens to the Bus and does by itself everything that belongs to it, so nobody else gives Eye Points or reputation.

	Progress.start()   Progress.step(now)            looks once a second: the goal, the player list, the gift for somebody who has nothing left
	Progress.eye(player, 5)                          Eye Points, only more and never less. A new rank brings its gift
	Progress.rep(player, -6)                         reputation. It stays between 0 and 100
	Progress.found(player, "boltbot")                this one is in his Guidebook now, and a small message says so. Real things that he sells get in by themselves, and the ones that he wins at the auction
	Progress.stat(player, "sold", 1)                 counts something in data.stats. Without a number: 1
	Progress.fair(player, "boltbot") -> 1 or 1.05    he has found the whole family: people think 5% more is still fair
	Progress.pull(player) -> 0.8 .. 1.25             how fast people come to his shop
	Progress.rich(player) -> 0.7 .. 1.5              how much more often they bring something Rare or better
	Progress.rank(player) -> 1 .. 5
	Progress.goal(player) -> { text, icon, have, need, go } or nil      first his two arranged customers, then his first own fake for the auction, then everything else
	Progress.trades = fn                             Offers sets it: may he trade with others? false = no, then nobody asks him to send something
	WISH   settings

	Somebody who is not here (not loaded yet, or gone) gets nothing, and the questions about him are answered as for a beginner.
]]
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Net)
local Bus, Clock, Profiles, Stock = require(script.Parent.Bus), require(script.Parent.Clock), require(script.Parent.Profiles), require(script.Parent.Stock)
local Progress = { trades = nil }

local LOOK = 0.9 -- seconds between two looks at everybody. The steps come every 0.2 seconds, so it is once a second
local LETTERS = 34 -- a longer text gets very small on the button with the goal
local DAY = 86400 -- a new Fake of the Day comes at midnight (UTC)
local GUESTS = 2 -- so many customers are arranged for him after the lesson (Tutorial)
local FIRST = 3 -- market days: so long he is new here
local BONUS = math.floor(Config.FAMILY_BONUS * 100 + 0.5) .. "%" -- so much more people pay for a family that is complete

local looked = 0 -- when we have looked at everybody
local today, counted = 1, {} -- the market day, and { [name] = true } for everybody who was already here today
local told = {} -- [player] = the goal that stands on his screen, as text
local poor = {} -- [player] = since when he has nothing left
local lists = {} -- [player] = his folder "leaderstats", for the player list

---------------------------------------------------------------- Eye Points and reputation
function Progress.eye(player, points)
	assert(type(points) == "number" and points >= 0 and points % 1 == 0, "Progress.eye: whole numbers from 0 on, not " .. tostring(points))
	local data = Profiles.get(player)
	if not data or points == 0 then return end
	local before = Rules.rank(data.eye)
	data.eye += points
	Profiles.tell(player, { eye = data.eye })
	local n, gift = Rules.rank(data.eye), 0
	if n == before then return end
	for i = before + 1, n do gift += Config.RANKS[i].gift end -- who jumps over a rank gets its gift too
	player:SetAttribute("Rank", n)
	Stock.earn(player, gift, "rank")
	Net.send(player, "rank", { n = n, gift = gift })
	Bus.fire("rank", player, n)
end
function Progress.rep(player, by)
	assert(type(by) == "number" and by == by, "Progress.rep: this is no number: " .. tostring(by)) -- 0/0 is not even the same as itself
	local data = Profiles.get(player)
	if not data then return end
	local rep = math.clamp(data.rep + by, 0, Config.REP.most)
	if rep == data.rep then return end
	data.rep = rep
	Profiles.tell(player, { rep = rep })
end
local function between(player, range) -- range[1] = without any reputation, range[2] = with all of it
	local data = Profiles.get(player)
	return range[1] + (range[2] - range[1]) * (data and data.rep or Config.REP.start) / Config.REP.most
end
function Progress.pull(player) return between(player, Config.REP.pull) end
function Progress.rich(player) return between(player, Config.REP.rich) end
function Progress.rank(player)
	local data = Profiles.get(player)
	return (Rules.rank(data and data.eye or 0))
end

---------------------------------------------------------------- Guidebook and numbers
function Progress.found(player, id)
	assert(Catalog.items[id], "Progress.found: nobody knows this thing: " .. tostring(id))
	local data, item = Profiles.get(player), Catalog.items[id]
	if not data or data.found[id] then return end
	local before = Rules.familyDone(data.found, item.family)
	data.found[id] = true
	Profiles.tell(player, { found = data.found })
	if data.left or player:GetAttribute("Learning") then return end -- sold while he was away: WELCOME BACK tells him. And his first day has enough to read
	local all = not before and Rules.familyDone(data.found, item.family)
	-- later: Sold ... comes in the same moment, and the stamp of the auction is still falling
	Net.send(player, "toast", { text = all and "All " .. item.family .. " found! They sell for " .. BONUS .. " more!" or "New in your Guidebook: " .. item.name .. "!", kind = "good", icon = "guide", long = all or nil, later = true })
end
function Progress.fair(player, id)
	local data = Profiles.get(player)
	return data and Rules.familyDone(data.found, Catalog.items[id].family) and 1 + Config.FAMILY_BONUS or 1
end
function Progress.stat(player, name, by)
	local data = Profiles.get(player)
	if not data then return end
	assert(data.stats[name], "Progress.stat: there is no number with this name: " .. tostring(name))
	data.stats[name] += by or 1
	Profiles.tell(player, { stats = data.stats })
end
local function count(player) -- a new market day for him. Who goes and comes back on the same day is not counted again
	if counted[player.Name] then return end
	counted[player.Name] = true
	Progress.stat(player, "days")
end

---------------------------------------------------------------- what to do next
local function forSale(item) return item.state ~= "fake" and not item.trophy end -- may stand on the shelf. Whether it is a fake that nobody has proven is a secret

local function treasure(player) -- the best thing in the back room that he could sell
	local best, most = nil, 0
	for _, item in Stock.items(player) do
		local worth = Rules.worth(item)
		if item.at == "back" and forSale(item) and item.sticker ~= "FAKE" and (worth > most or worth == most and item.uid < best.uid) then best, most = item, worth end
	end
	return best
end
local function save(player, need, text, icon, go) -- a goal that he has to save coins for
	return { text = text, icon = icon, have = math.min(Stock.all(player), need), need = need, go = go }
end
local function firstFake(player, data) -- has he a proven fake that he could send to his first auction now?
	if data.stats.days > FIRST or data.extra.nights > 0 or Clock.phase ~= "Shop" then return false end
	if not Profiles.safe(player) or Progress.trades and Progress.trades(player) == false then return false end -- the auction would not take it
	local has = false
	for _, item in Stock.items(player) do
		if item.at == "auction" then return false end -- something of him is on its way already
		has = has or item.state == "fake" and Rules.sendable(Stock.view(item))
	end
	return has
end

function Progress.goal(player)
	local data = Profiles.get(player)
	if not data then return nil end
	if data.first.guests < GUESTS then return { text = "Serve your customers!", icon = "hand", go = "shop" } end
	if firstFake(player, data) then return { text = "Send your fake to the auction!", icon = "hammer", go = "tonight" } end
	local item = Stock.slot(player) and treasure(player)
	if item then
		local name = Catalog.items[item.id].name
		local text = "Put your " .. name .. " on the shelf!"
		return { text = #text <= LETTERS and text or "Sell your " .. name .. "!", icon = "tag", go = "stock" }
	end
	if not data.daily or data.daily.day < Profiles.time() // DAY then return { text = "New Fake of the Day!", icon = "glass", go = "daily" } end
	for _, tool in Config.TOOLS do
		if not data.tools[tool.id] then return save(player, tool.price, "Buy the " .. tool.name .. "!", tool.id, "tools") end
	end
	local shop = Config.SHOP[data.shop + 1]
	local level = workspace:GetAttribute("Special") -- what comes last in the auction of tonight
	local need = Config.LEVELS[level] and Config.LEVELS[level].price * Config.AUCTION.most or 0 -- nobody can bid more than this
	local all = Stock.all(player)
	-- saving for the next shop takes many days. In between the special thing of tonight is the goal, but only when he can really have so much until then. Somebody who is new here has enough to do
	if data.stats.days > FIRST and data.shop > 1 and all < need and (not shop or all >= need / 2) then return save(player, need, "Tonight: " .. (level == "Epic" and "an " or "a ") .. level .. "! Bring " .. Rules.money(need), "hammer", "tonight") end
	if shop then return save(player, shop.price, "Build the " .. shop.name .. "!", "shop", "upgrade") end
	local _, _, rank = Rules.rank(data.eye)
	if rank then return { text = "Next Eye Rank: " .. rank.name, icon = "eye", have = data.eye, need = rank.at, go = "book" } end
	local n = 0
	for _, id in Catalog.launch do if data.found[id] then n += 1 end end
	return n < #Catalog.launch and { text = "Find all collectibles!", icon = "guide", have = n, need = #Catalog.launch, go = "book" } or nil -- a weekly drop brings the goal back
end
local function words(goal) return goal and goal.text .. " " .. tostring(goal.have) .. "/" .. tostring(goal.need) or "" end -- two goals with the same words look the same

---------------------------------------------------------------- once a second
local function rescue(player, data, now) -- without coins and things nobody could go on playing
	local broke = data.coins < Config.RESCUE.below and not (data.auction and forSale(data.auction.item))
	for _, item in data.items do broke = broke and not forSale(item) end
	if not broke then poor[player] = nil return end
	poor[player] = poor[player] or now
	local day = game.JobId .. "/" .. today
	if now - poor[player] < Config.RESCUE.wait or data.gift == day then return end
	data.gift = day
	Stock.earn(player, Config.RESCUE.gift, "gift")
	Net.send(player, "toast", { text = "A gift from the market: " .. Rules.money(Config.RESCUE.gift) .. ". Look twice!", kind = "good", icon = "gift", coins = Config.RESCUE.gift })
end

function Progress.step(now)
	if now - looked < LOOK then return end
	looked = now
	for player, data in Profiles.all() do
		rescue(player, data, now)
		local goal = Progress.goal(player)
		if words(goal) ~= told[player] then
			told[player] = words(goal)
			Profiles.tell(player, { goal = goal or false })
		end
		local list = lists[player]
		if list then list["Coins"].Value, list["Eye Points"].Value = data.coins, data.eye end
	end
end

---------------------------------------------------------------- it listens
local function playerList(player, data) -- Roblox shows the numbers of a folder with this name next to his name
	local list = Instance.new("Folder")
	list.Name = "leaderstats"
	for _, q in { { "Coins", data.coins }, { "Eye Points", data.eye } } do
		local x = Instance.new("IntValue")
		x.Name, x.Value, x.Parent = q[1], q[2], list
	end
	list.Parent = player
	lists[player] = list
end

function Progress.start()
	Bus.on("ready", function(player, data)
		player:SetAttribute("Rank", Progress.rank(player))
		if typeof(player) == "Instance" then playerList(player, data) end -- not the stand-ins of the tests
		count(player)
	end)
	Bus.on("leaving", function(player) told[player], poor[player], lists[player] = nil, nil, nil end)
	Bus.on("phase", function(_, _, day)
		if day == today then return end
		today, counted = day, {}
		for player in Profiles.all() do count(player) end
	end)

	Bus.on("over", function(player, deal)
		Progress.eye(player, deal.over.eye or 0)
		Progress.rep(player, deal.over.rep or 0)
	end)
	Bus.on("sold", function(player, item, price, by)
		local data = Profiles.get(player)
		if not data or by == "shopper" and item.fake then return end -- he will come back with it and want his coins: that was no sale
		data.stats.best = math.max(data.stats.best, price)
		Progress.stat(player, "sold")
		if not item.fake then Progress.found(player, item.id) end -- in the shop a real one never comes back, and at the auction the stamp has shown it to everybody
		if by == "shopper" then Progress.rep(player, Config.REP.sold) end
	end)
	Bus.on("bought", function(player, item, _, from) -- won at the auction. About a thing from a customer or a stall nobody may say that it is real
		if from == "auction" and not item.fake then Progress.found(player, item.id) end
	end)
	Bus.on("returned", function(player, _, _, away) if not away then Progress.rep(player, Config.REP.angry) end end) -- away: he was not here and could do nothing about it. Staying away costs nobody a star
	Bus.on("laughed", function(player, _, _, away) if not away then Progress.rep(player, Config.REP.laugh) end end)
	Bus.on("caught", function(player) Progress.stat(player, "caught") end)
	Bus.on("fooled", function(player, _, n) Progress.stat(player, "fooled", n) end)
	Bus.on("called", function(player, right, _, what)
		Progress.stat(player, "calls")
		if not right then return end
		Progress.stat(player, "right")
		Progress.eye(player, Config.EYE[what == "lot" and "call" or what])
	end)
	Bus.on("claimed", function(player, _, answer) if answer == "odd" then Progress.eye(player, Config.EYE.odd) end end)

	Bus.hello("me.goal", function(player)
		local goal = Progress.goal(player)
		told[player] = words(goal)
		return goal
	end)
	Net.handle("settings", { music = "int", sound = "int", voice = "int?", buzz = "bool?" }, function(player, wish)
		local data = Profiles.get(player)
		if not data then return false, "loading" end
		for _, k in { "music", "sound", "voice" } do if wish[k] then data.settings[k] = math.min(wish[k], Config.SETTINGS.most) end end
		if wish.buzz ~= nil then data.settings.buzz = wish.buzz end
		Profiles.tell(player, { settings = data.settings })
		return true
	end)
end

return Progress
