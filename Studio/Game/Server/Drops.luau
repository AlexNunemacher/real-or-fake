--[[
	REAL OR FAKE - the weekly drop: on its day (Config.DROPS) a new family of collectibles comes into the game, everywhere in the world at the same moment.

	Drops.start()   Drops.step()
	Drops.news() -> "NEW: TEDDIES!" or nil      a line for the newspaper in the first week
	Attribute `Drops` of workspace = number of the UTC day: the devices open the same families with it (Rules.drops).
	Event `drop` (family): it came right now, while people are playing.
	It stands before all modules that make items (Main), so nobody uses the list of yesterday.
]]
local Game = game:GetService("ReplicatedStorage").Game
local Rules, Net = require(Game.Rules), require(Game.Net)
local Bus, Profiles = require(script.Parent.Bus), require(script.Parent.Profiles)
local Drops = {}

local WEEK = 7
local day, family, since

local function open(d)
	day = d
	family, since = Rules.drops(d)
	workspace:SetAttribute("Drops", d)
end
function Drops.news() return family and since < WEEK and "NEW: " .. string.upper(family) .. "!" or nil end
function Drops.step()
	local d = Profiles.time() // 86400
	if d == day then return end
	local old = family
	open(d)
	if family == old then return end
	Bus.fire("drop", family)
	Net.all("toast", { text = "New in the market: " .. family .. "!", kind = "good", icon = "gift", long = true })
end
function Drops.start() open(Profiles.time() // 86400) end

return Drops
