--[[
	REAL OR FAKE - a small door for testing, ONLY in Studio. On a real server it stays shut.
	Press Play, change to the view of the server and write into the command bar, for example:
		workspace:SetAttribute("Do", "coins 5000")
	coins 5000             everybody gets so many coins
	item boltbot           everybody gets this thing, a real one
	item boltbot Good      ... a fake one: Lazy, Decent, Good or Perfect
	tools                  everybody owns all tools
	shop                   everybody gets the next bigger shop
	learned                the first five minutes are skipped
	next                   the part of the day that runs now ends
	offer throws5          the same as if everybody had bought it (Config.OFFERS). For passes only until he leaves
	wish serve             the same as if the player had pressed it. With fields:  wish deal {"act":"buy"}
	The answer stands in the attribute Done.
]]
local HttpService, RunService = game:GetService("HttpService"), game:GetService("RunService")
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Net = require(Game.Config), require(Game.Catalog), require(Game.Net)
local S = script.Parent
local Forge, Clock, Profiles, Stock, Offers = require(S.Forge), require(S.Clock), require(S.Profiles), require(S.Stock), require(S.Offers)
local Door = {}
local rng = Random.new()

local ORDERS = {}
function ORDERS.coins(player, n) Stock.earn(player, math.clamp(math.floor(tonumber(n) or 1000), 1, 1e9), "gift") end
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
function ORDERS.learned(player) return ORDERS.wish(player, "tut", '{"act":"skip"}') end

function Door.open(text) -- does what the text says, answers in words
	local words = string.split(text, " ")
	if words[1] == "next" then Clock.skip() return "next" end
	local order = ORDERS[words[1]]
	if not order then return "I do not know: " .. words[1] end
	local out = {}
	for player in Profiles.all() do
		local rest = words[1] == "wish" and table.concat(words, " ", 3) or words[3]
		table.insert(out, player.Name .. ": " .. (order(player, words[2], rest ~= "" and rest or nil) or "done"))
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
