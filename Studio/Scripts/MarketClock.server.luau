--[[
	REAL OR FAKE - the market day (times from the Game Plan, section 2)
	It only writes attributes on workspace. MarketLife (on every device) turns them into light, clock and countdown.
	When the real auction code exists, it writes the same attributes and this file can go.
	For a quick look at the night: set the attribute Speed on this script to 10.
]]
local SHOP, BELL, AUCTION, RESULTS = 190, 15, 140, 15
local day = 0
while true do
	local speed = math.max(script:GetAttribute("Speed") or 1, 0.01)
	day += 1
	workspace:SetAttribute("Day", day)
	workspace:SetAttribute("DayLength", (SHOP + BELL + AUCTION + RESULTS) / speed)
	workspace:SetAttribute("NextAuction", workspace:GetServerTimeNow() + (SHOP + BELL) / speed)
	workspace:SetAttribute("Look", "Day")
	task.wait(SHOP / speed)
	workspace:SetAttribute("Look", "Bell")
	task.wait(BELL / speed)
	workspace:SetAttribute("Look", "Night")
	task.wait((AUCTION + RESULTS) / speed)
end
