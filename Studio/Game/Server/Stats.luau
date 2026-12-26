--[[
	REAL OR FAKE - tells the creator page of Roblox what happens in the game (Creator Hub, Analytics: Economy, Funnels, Custom events), so you can see there
	where the coins come from and where they go, how far new players get, and how well people spot fakes. It changes nothing in the game.
	Roblox counts only in the published game, never in Studio. New numbers appear there after about a day.

	Stats.start()
	    Economy     every coin that comes or goes, with its reason (customer, stall, shopper, auction, tool, upgrade ...)
	    Funnel      the first five minutes: joined, robot, buy, worn, stall, auction. Where do new players give up?
	    Talk        how a talk ended. Fields: bought, sent, left ... / real, Lazy, Good ... / Common, Rare ...
	    Call        1 = right, 0 = wrong, so the average is the share of right calls. Fields: lot, special or daily / real, Lazy ... / level
	    NeverWrong  somebody has called very often on this visit and was (nearly) never wrong: are there cheats? The number = his calls. Once per visit, see Config.NEVER_WRONG
	    Fooled      so many people believed your fake.        Rank      a new Eye Rank
	    Night       somebody was at an auction. The number = how many real players were there
	    Offer       what costs Robux. Fields: gold, kit, host ... / card (he saw the card), open (he looked at the list), asked (the window of Roblox opened), bought, used
	    Left        somebody goes home. The number = his minutes. Fields: fooled or fine (has he lost coins with a fake in the last 5 minutes?)
	Stats.step1(player, name)      a step of the first five minutes is done (Tutorial)
	Roblox takes 120 events a minute and 20 more for every player. A full server sends about 110.
]]
local AnalyticsService = game:GetService("AnalyticsService")
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog = require(Game.Config), require(Game.Catalog)
local S = script.Parent
local Bus, Stock = require(S.Bus), require(S.Stock)
local Stats = {}
local STEPS = { joined = 1, robot = 2, buy = 3, worn = 4, stall = 5, auction = 6 }
local FIELD = { Enum.AnalyticsCustomFieldKeys.CustomField01.Name, Enum.AnalyticsCustomFieldKeys.CustomField02.Name, Enum.AnalyticsCustomFieldKeys.CustomField03.Name }

local SOFT = 300 -- seconds: who leaves so soon after buying a fake may have left because of it

function Stats.send(kind, player, ...) -- a test replaces it. Nothing here may ever stop the game
	if typeof(player) == "Instance" then pcall(AnalyticsService[kind], AnalyticsService, player, ...) end
end
local function event(player, name, value, ...)
	local fields = {}
	for i, v in { ... } do fields[FIELD[i]] = tostring(v) end
	Stats.send("LogCustomEvent", player, name, value, fields)
end
local function kind(item) return item.fake and item.fake.tier or item.odd and "Factory Error" or "real" end

function Stats.step1(player, name) Stats.send("LogOnboardingFunnelStepEvent", player, STEPS[name], name) end

function Stats.start()
	Bus.on("ready", function(player, data) if data.tut == 0 then Stats.step1(player, "joined") end end)
	Bus.on("coins", function(player, by, why)
		Stats.send("LogEconomyEvent", player, by > 0 and Enum.AnalyticsEconomyFlowType.Source or Enum.AnalyticsEconomyFlowType.Sink, "Coins", math.abs(by), Stock.all(player), why or "other")
	end)
	Bus.on("over", function(player, deal) event(player, "Talk", 1, deal.over.how, kind(deal.item), Catalog.items[deal.item.id].level) end)
	Bus.on("called", function(player, right, item, what) event(player, "Call", right and 1 or 0, what, kind(item), Catalog.items[item.id].level) end)
	Bus.on("fooled", function(player, item, count) event(player, "Fooled", count, kind(item), Catalog.items[item.id].level) end)
	Bus.on("rank", function(player, n) event(player, "Rank", n) end)
	Bus.on("night", function(player, players) event(player, "Night", players) end)
	Bus.on("offer", function(player, id, what) event(player, "Offer", 1, id, what) end)

	local came, fooled = {}, {} -- [player] = when he came, when he found out that he had bought a fake
	local calls = {} -- [player] = { n = so often he has called on this visit, wrong = so often he was wrong, told = the event is sent }
	Bus.on("ready", function(player) came[player], calls[player] = os.clock(), { n = 0, wrong = 0 } end)
	Bus.on("called", function(player, right)
		local q, limit = calls[player], Config.NEVER_WRONG
		if not q then return end
		q.n, q.wrong = q.n + 1, q.wrong + (right and 0 or 1)
		if q.told or q.n < limit.calls or q.wrong > limit.wrong then return end
		q.told = true
		event(player, "NeverWrong", q.n)
	end)
	Bus.on("bought", function(player, item, _, from) if from == "auction" and item.fake then fooled[player] = os.clock() end end)
	for _, name in { "returned", "laughed" } do Bus.on(name, function(player) fooled[player] = os.clock() end) end -- what he has bought from a customer was a fake
	Bus.on("leaving", function(player)
		local now = os.clock()
		if came[player] then event(player, "Left", math.floor((now - came[player]) / 60), fooled[player] and now - fooled[player] < SOFT and "fooled" or "fine") end
		came[player], fooled[player], calls[player] = nil, nil, nil
	end)
end

return Stats
