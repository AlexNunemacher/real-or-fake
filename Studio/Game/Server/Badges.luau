--[[
	REAL OR FAKE - the badges of Roblox. They stand on his profile, where his friends can see what he has done here. Which ones there are and what they need: Config.BADGES.
	They are made in the Creator Hub. As long as the number of a badge is 0 there is nothing to give, and nothing happens.
	What he has done lies in his saved game. So who has earned a badge before it was made, or while Roblox did not answer, gets it on his next visit.

	Badges.start()
	Badges.roblox      owns(player, list) -> { [asset] = true }, what he has already      give(player, asset)      Both wait and may fail. A test puts its own functions there
]]
local BadgeService = game:GetService("BadgeService")
local Config = require(game:GetService("ReplicatedStorage").Game.Config)
local Bus, Profiles = require(script.Parent.Bus), require(script.Parent.Profiles)
local Badges = {}
local TRIES, REST = 3, 10 -- Roblox does not answer: so often he asks, and after so many seconds again
local DONE = { -- [id] = how much of it he has done
	open = function(data) return data.first.open and 1 or 0 end,
	caught = function(data) return data.stats.caught end,
	fooled = function(data) return data.stats.fooled end,
	card = function(data) return data.card.full end,
	shop = function(data) return data.shop end,
}
local has = {} -- [player] = { [asset] = true }. Nothing = Roblox has not said yet which ones he has

Badges.roblox = {
	owns = function(player, list)
		local his = {}
		for _, q in BadgeService:GetUserBadgesAsync(player.UserId, list) do his[q.BadgeId] = true end
		return his
	end,
	give = function(player, asset) BadgeService:AwardBadgeAsync(player.UserId, asset) end,
}

local function ask(player, what, x) -- waits
	for try = 1, TRIES do
		local ok, answer = pcall(Badges.roblox[what], player, x)
		if ok then return answer end
		task.wait(REST)
		if not Profiles.get(player) then return nil end
	end
	return nil
end
local function look(player)
	local data, his = Profiles.get(player), has[player]
	if not data or not his then return end
	for _, q in Config.BADGES do
		if q.asset > 0 and not his[q.asset] and DONE[q.id](data) >= q.goal then
			his[q.asset] = true -- asked for once on this visit, whatever Roblox says
			task.spawn(ask, player, "give", q.asset)
		end
	end
end

function Badges.start()
	local list = {}
	for _, q in Config.BADGES do if q.asset > 0 then table.insert(list, q.asset) end end
	if #list == 0 then return end
	Bus.on("ready", function(player)
		task.spawn(function()
			local his = ask(player, "owns", list)
			if his and Profiles.get(player) then has[player] = his; look(player) end
		end)
	end)
	for _, event in { "open", "caught", "fooled", "card", "level" } do Bus.on(event, look) end -- Tutorial, Progress, Daily and Shops have written it down already
	Bus.on("leaving", function(player) has[player] = nil end)
end

return Badges
