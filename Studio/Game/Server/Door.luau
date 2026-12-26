--[[
	REAL OR FAKE - a small door for testing, ONLY in Studio. On a real server it stays shut.
	Press Play, change to the view of the server and write into the command bar, for example:
		workspace:SetAttribute("Do", "coins 5000")
	coins 5000             everybody gets so many coins
	item boltbot           everybody gets this thing, a real one
	item boltbot Good      ... a fake one: Lazy, Decent, Good or Perfect
	tools                  everybody owns all tools
	shop                   everybody gets the next bigger shop
	learned                the lesson, the first two customers and all hints are over
	lesson 2               the lesson begins anew with this step: 1 = robot, 2 = card, 3 = small auction
	hints                  all hints come once more
	next                   the part of the day that runs now ends
	night                  the same as if everybody had just seen his first real auction to the end
	away 8                 the same as if everybody had been away for so many hours: WELCOME BACK
	daily 6                the card of the Fake of the Day has so many marks, and everybody may guess once more
	offer throws5          the same as if everybody had bought it (Config.OFFERS). For passes only until he leaves
	wish serve             the same as if the player had pressed it. With fields:  wish deal {"act":"buy"}
	Player2: coins 5000    only the player with this name
	The answer stands in the attribute Done.
]]
local HttpService, RunService = game:GetService("HttpService"), game:GetService("RunService")
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Net = require(Game.Config), require(Game.Catalog), require(Game.Net)
local S = script.Parent
local Bus, Forge, Clock, Profiles, Stock = require(S.Bus), require(S.Forge), require(S.Clock), require(S.Profiles), require(S.Stock)
local Offers, Shoppers, Daily, Tutorial = require(S.Offers), require(S.Shoppers), require(S.Daily), require(S.Tutorial)
local Door = {}
local rng = Random.new()

local function whole(text, usual, least, most) return math.clamp(math.floor(tonumber(text) or usual), least, most) end

local ORDERS = {}
function ORDERS.coins(player, n) Stock.earn(player, whole(n, 1000, 1, 1e9), "gift") end
function ORDERS.item(player, id, tier)
	if not Catalog.items[id] or tier and not Config.TIERS[tier] then return "there is no such thing" end
	local item = Forge.make(rng, { id = id, fake = tier ~= nil, tier = tier })
	item.from, item.paid = "gift", 0
	Stock.add(player, item)
end
function ORDERS.tools(player)
	local tools = Profiles.get(player).tools
	for _, q in Config.TOOLS do tools[q.id] = true end
	Profiles.tell(player, { tools = tools })
end
function ORDERS.wish(player, name, fields)
	local data = {}
	if fields then
		local ok, x = pcall(HttpService.JSONDecode, HttpService, fields)
		if not ok then return "the fields are no JSON" end
		data = x
	end
	local ok, answer = Net.call(name, player, data)
	return tostring(ok) .. " " .. (type(answer) == "table" and "(table)" or tostring(answer))
end
function ORDERS.shop(player)
	local nxt = Config.SHOP[Profiles.get(player).shop + 1]
	if not nxt then return "it is the biggest already" end
	Stock.earn(player, nxt.price, "gift")
	return ORDERS.wish(player, "upgrade")
end
function ORDERS.offer(player, id) if not Offers.gift(player, id) then return "there is no such offer" end end
function ORDERS.learned(player)
	ORDERS.wish(player, "tut", '{"act":"skip"}') -- ends what runs. That his two customers are over too Tutorial sees by itself
	local data = Profiles.learned(Profiles.get(player))
	Profiles.tell(player, { tut = data.tut, first = data.first, hints = data.hints })
end
function ORDERS.lesson(player, n) Tutorial.again(player, whole(n, 1, 1, 3)) end
function ORDERS.hints(player) ORDERS.wish(player, "hint") end
function ORDERS.night(player)
	Profiles.get(player).extra.nights = 0
	Bus.fire("night", player, 1)
end
function ORDERS.away(player, hours)
	local news = Shoppers.absent(player, whole(hours, 8, 0, 1000))
	return news and #news.sold .. " sold, " .. #news.back .. " came back" or "nothing to tell"
end
function ORDERS.daily(player, n) Daily.card(player, whole(n, Config.DAILY.days - 1, 0, Config.DAILY.days)) end

function Door.open(text) -- does what the text says, answers in words
	local only, order = string.match(text, "^([%w_]+): (.+)$")
	local words = string.split(order or text, " ")
	if words[1] == "next" then Clock.skip() return "next" end
	local fn = ORDERS[words[1]]
	if not fn then return "I do not know: " .. words[1] end
	local out = {}
	for player in Profiles.all() do
		if only and player.Name ~= only then continue end
		local rest = words[1] == "wish" and table.concat(words, " ", 3) or words[3]
		table.insert(out, player.Name .. ": " .. (fn(player, words[2], rest ~= "" and rest or nil) or "done"))
	end
	return #out > 0 and table.concat(out, ", ") or "nobody is here"
end

function Door.start()
	if not RunService:IsStudio() or not RunService:IsRunning() then return end
	workspace:GetAttributeChangedSignal("Do"):Connect(function()
		local text = workspace:GetAttribute("Do")
		if type(text) ~= "string" or text == "" then return end
		workspace:SetAttribute("Do", nil)
		local ok, answer = pcall(Door.open, text)
		workspace:SetAttribute("Done", tostring(answer))
		if not ok then warn("[Real or Fake] Door: " .. tostring(answer)) end
	end)
end

return Door
